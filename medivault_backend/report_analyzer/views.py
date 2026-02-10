import os
import uuid
import io
import json
import logging
import time
from django.utils import timezone
import base64
from typing import List, Dict, Any
import fitz
from PIL import Image
import pytesseract
import requests
from urllib.parse import quote
from django.conf import settings
from django.http import FileResponse
from django.shortcuts import get_object_or_404
from django.core.files.base import ContentFile
from django.urls import reverse
from django.http import FileResponse, Http404
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.parsers import MultiPartParser, FormParser
from rest_framework.permissions import IsAuthenticated
from .models import UserReport, TemporaryToken
from django.urls import reverse


# --- Configuration ---
pytesseract.pytesseract.tesseract_cmd = r"C:\Program Files\Tesseract-OCR\tesseract.exe"
logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)

# Gemini API Configuration
GEMINI_API_KEY = os.environ.get("GEMINI_API_KEY", "") or "AIzaSyD7P39y3RB0NguLTNEB6ElyxrGiwH7u1FY"
GEMINI_MODEL = "gemini-2.5-flash-preview-05-20"
GEMINI_URL_TEMPLATE = (
    "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={key}"
)

# ---------------- PDF to Image Helper ----------------
def _convert_pdf_to_images(pdf_content: bytes) -> List[Dict[str, str]]:
    image_parts = []
    try:
        doc = fitz.open(stream=pdf_content, filetype="pdf")
        for page_num in range(len(doc)):
            page = doc.load_page(page_num)
            pix = page.get_pixmap(dpi=300)
            img_bytes = pix.tobytes("png")
            img = Image.open(io.BytesIO(img_bytes))
            img.thumbnail((1000, 1000), Image.LANCZOS)
            output = io.BytesIO()
            img.save(output, format="PNG")
            img_bytes = output.getvalue()
            image_parts.append(
                {
                    "mimeType": "image/png",
                    "data": base64.b64encode(img_bytes).decode("utf-8"),
                }
            )
        doc.close()
    except Exception as e:
        logger.error(f"Failed to convert PDF to images: {e}")
        return []
    return image_parts


# ---------------- Gemini Multimodal Extraction ----------------
def _call_gemini_multimodal_extraction(
    api_key: str, content_parts: List[Dict[str, str]]
) -> Dict[str, Any]:
    if not api_key:
        logger.warning("Gemini API key missing.")
        return {}

    url = GEMINI_URL_TEMPLATE.format(model=GEMINI_MODEL, key=api_key)
    headers = {"Content-Type": "application/json"}
    max_retries = 3

    prompt_part = {
        "text": """
You are analyzing a medical blood test report.
⚠️ IMPORTANT: Always return results in the following strict JSON structure:

{
  "detectedTests": ["Hemoglobin", "WBC", "Platelets", ...],
  "analysisData": [
    {
      "testName": "Hemoglobin",
      "value": 13.5,
      "unit": "g/dL",
      "normalLower": 12.0,
      "normalUpper": 16.0
    },
    {
      "testName": "WBC",
      "value": 6700,
      "unit": "cells/uL",
      "normalLower": 4000,
      "normalUpper": 11000
    }
  ]
}

Rules:
- NEVER skip a test that is visible.
- If you are unsure of exact normal ranges, set "normalLower" and "normalUpper" to null.
- Do not include text commentary, only JSON.
"""
    }

    full_content = [prompt_part] + [{"inlineData": part} for part in content_parts]

    payload = {
        "contents": [{"parts": full_content}],
        "generationConfig": {"responseMimeType": "application/json"},
    }

    for attempt in range(max_retries):
        try:
            r = requests.post(url, headers=headers, json=payload, timeout=90)
            r.raise_for_status()
            text_part = r.json()["candidates"][0]["content"]["parts"][0]["text"]
            extracted_data = json.loads(text_part)

            if isinstance(extracted_data, dict):
                analysis_data = extracted_data.get("analysisData", [])
                # Fix swapped ranges
                for item in analysis_data:
                    nl, nu = item.get("normalLower"), item.get("normalUpper")
                    if (
                        isinstance(nl, (int, float))
                        and isinstance(nu, (int, float))
                        and nl > nu
                    ):
                        item["normalLower"], item["normalUpper"] = nu, nl
                return extracted_data
            else:
                logger.warning("Gemini response was not a dictionary. Returning empty.")
                return {}
        except requests.exceptions.RequestException:
            if attempt < max_retries - 1:
                time.sleep(2**attempt)
            else:
                logger.exception("Gemini multimodal extraction failed after all retries.")
                return {}
        except Exception as e:
            logger.warning(f"Failed parsing Gemini response: {e}. Returning empty.")
            return {}
    return {}


# ---------------- Explanations & Formatting ----------------
TEST_EXPLANATIONS = {
    "Hemoglobin": {
        "High": "High hemoglobin can be caused by dehydration or polycythemia.",
        "Low": "Low hemoglobin indicates anemia, possibly from iron deficiency.",
        "Normal": "Your hemoglobin level is within the normal range.",
    },
    "WBC": {
        "High": "High WBC suggests infection or inflammation.",
        "Low": "Low WBC increases infection risk, may be viral or other cause.",
        "Normal": "Your WBC count is within the normal range.",
    },
    "AST/ALT Ratio": {
        "High": "High ratio may indicate liver damage.",
        "Low": "Low ratio is usually not concerning.",
        "Normal": "Your AST/ALT ratio is within the normal range.",
    },
    "GGT": {
        "High": "High GGT can indicate liver/bile duct issues or alcohol use.",
        "Low": "Low GGT is usually not a concern.",
        "Normal": "Your GGT level is within the normal range.",
    },
}


def _get_test_explanation(test_name: str, status: str) -> str:
    key = test_name.split("(")[0].strip()
    return TEST_EXPLANATIONS.get(key, {}).get(
        status, f"Your {key} test is {status.lower()}."
    )


def _format_analysis_result(data: List[Dict[str, Any]]) -> str:
    if not data:
        return "No test results were detected."
    lines = []
    for item in data:
        name = item.get("testName", "Unknown")
        value = item.get("value")
        unit = item.get("unit", "")
        nl, nu = item.get("normalLower"), item.get("normalUpper")
        val_str = str(value) if value is not None else "N/A"

        status_flag, status_text = "🟢 Normal", "Normal"
        try:
            v = float(value)
            if nu is not None and v > float(nu):
                status_flag, status_text = "🔴 High", "High"
            elif nl is not None and v < float(nl):
                status_flag, status_text = "🔵 Low", "Low"
        except (ValueError, TypeError):
            status_flag, status_text = "⚪ N/A", "N/A"

        rng = f" (Normal range: {nl} - {nu})" if (nl or nu) else ""
        line = f"**{name}**: {val_str} {unit} {status_flag}{rng}"
        line += f"\n  - **Insight**: {_get_test_explanation(name, status_text)}"
        lines.append(line)
    return "\n\n".join(lines)


# ---------------- API VIEWS ----------------
class AnalyzeReportView(APIView):
    parser_classes = (MultiPartParser, FormParser)
    permission_classes = [IsAuthenticated]

    def post(self, request, *args, **kwargs):
        if "report_file" not in request.FILES:
            return Response({"detail": "No file uploaded."}, status=400)

        report_file = request.FILES["report_file"]
        filename = report_file.name
        content = report_file.read()

        try:
            # prepare content
            if filename.lower().endswith(".pdf"):
                content_parts = _convert_pdf_to_images(content)
            else:
                img = Image.open(io.BytesIO(content))
                img.thumbnail((1000, 1000), Image.LANCZOS)
                out = io.BytesIO()
                fmt = "JPEG" if filename.lower().endswith((".jpg", ".jpeg")) else "PNG"
                img.save(out, format=fmt)
                img_bytes = out.getvalue()
                content_parts = [
                    {
                        "mimeType": "image/jpeg" if fmt == "JPEG" else "image/png",
                        "data": base64.b64encode(img_bytes).decode("utf-8"),
                    }
                ]

            ai_res = _call_gemini_multimodal_extraction(GEMINI_API_KEY, content_parts)

            if not isinstance(ai_res, dict):
                detected, data, result_txt = (
                    ["No test detected"],
                    [],
                    "Analysis failed. Please try a clearer file.",
                )
            else:
                data = ai_res.get("analysisData", [])
                detected = ai_res.get("detectedTests", []) or [
                    d.get("testName") for d in data if d.get("testName")
                ]
                if not detected:
                    detected, result_txt = ["No test detected"], "Analysis failed."
                else:
                    result_txt = _format_analysis_result(data)

            report = UserReport.objects.create(
                user=request.user,
                file=ContentFile(content, name=filename),
                filename=filename,
                analysis_data=data,
                raw_ocr_text="Analyzed via Gemini multimodal",
            )

            return Response(
                {
                    "analysis_id": str(report.id),
                    "detected_tests": detected,
                    "analysis_data": data,
                    "analysis_result": result_txt,
                }
            )

        except Exception as e:
            logger.exception("Analysis pipeline crashed")
            return Response({"detail": str(e)}, status=500)


class ReportListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, *args, **kwargs):
        reports = UserReport.objects.filter(user=request.user).order_by("-uploaded_at")
        data = [
            {
                "id": str(r.id),
                "filename": r.filename,
                "uploaded_at": r.uploaded_at.strftime("%Y-%m-%d %H:%M"),
                "file_url": request.build_absolute_uri(r.file.url),
                "has_analysis": bool(r.analysis_data),
            }
            for r in reports
        ]
        return Response(data)


class GetAnalysisView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, *args, **kwargs):
        report_id = request.data.get("report_id")
        selected_tests = request.data.get("selected_tests")
        if not report_id:
            return Response(
                {"detail": "report_id is required."}, status=status.HTTP_400_BAD_REQUEST
            )
        try:
            report = get_object_or_404(UserReport, id=report_id, user=request.user)
            stored_data = report.analysis_data or []

            if not selected_tests:
                if not stored_data:
                    return Response(
                        {
                            "analysis_data": [],
                            "analysis_result": "No analysis data found.",
                        },
                        status=status.HTTP_200_OK,
                    )
                analysis_result_text = _format_analysis_result(stored_data)
                return Response(
                    {
                        "analysis_data": stored_data,
                        "analysis_result": analysis_result_text,
                    },
                    status=status.HTTP_200_OK,
                )

            # filter for selected tests
            found_tests = [
                item for item in stored_data if item.get("testName") in selected_tests
            ]
            if found_tests:
                analysis_result_text = _format_analysis_result(found_tests)
                return Response(
                    {"analysis_data": found_tests, "analysis_result": analysis_result_text},
                    status=status.HTTP_200_OK,
                )

            return Response(
                {
                    "analysis_data": [],
                    "analysis_result": "Could not find a targeted analysis for the selected tests.",
                },
                status=status.HTTP_200_OK,
            )
        except UserReport.DoesNotExist:
            return Response(
                {"detail": "Report not found."}, status=status.HTTP_404_NOT_FOUND
            )
        except Exception as e:
            logger.exception("GetAnalysisView failed.")
            return Response(
                {"detail": f"Unexpected error: {e}"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
class GenerateDownloadTokenView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, *args, **kwargs):
        report_id = request.data.get("report_id")
        if not report_id:
            return Response({'error': 'Report ID is required.'}, status=status.HTTP_400_BAD_REQUEST)
        
        report = get_object_or_404(UserReport, id=report_id, user=request.user)

        # Invalidate any existing tokens for this report to prevent abuse
        TemporaryToken.objects.filter(report=report).delete()

        # Create a new token with a unique UUID key
        temp_token = TemporaryToken.objects.create(user=request.user, report=report)

        # Quote the filename to handle spaces and special characters.
        encoded_filename = quote(os.path.basename(report.file.name))

        download_url = request.build_absolute_uri(
            reverse("secure_report_download", kwargs={"token_key": str(temp_token.key), "filename": encoded_filename})
        )
        return Response({"download_url": download_url}, status=status.HTTP_200_OK)


class SecureReportDownloadView(APIView):
    # This view does not need IsAuthenticated because the token provides authorization.
    def get(self, request, token_key, filename, *args, **kwargs):
        try:
            # ⚡️ FIX: Explicitly cast the token_key string to a UUID object.
            # This is the crucial step to resolve the database type mismatch.
            token_uuid = uuid.UUID(token_key)
            
            token = get_object_or_404(TemporaryToken, key=token_uuid)

            if not token.is_valid():
                token.delete()
                return Response({"detail": "Token is expired."}, status=status.HTTP_401_UNAUTHORIZED)

            report = token.report
            if os.path.basename(report.file.name) != filename:
                return Response({"detail": "Filename mismatch."}, status=status.HTTP_400_BAD_REQUEST)

            # Delete the token to ensure it's single-use.
            token.delete()

            # Serve the file to the client with correct headers for download.
            file_path = report.file.path
            if not os.path.exists(file_path):
                raise Http404("File not found on server.")

            response = FileResponse(open(file_path, 'rb'), as_attachment=True, filename=report.filename)
            response['Content-Type'] = 'application/octet-stream'
            return response

        except (ValueError, TemporaryToken.DoesNotExist, Http404) as e:
            return Response({"detail": f"Invalid or expired token: {e}"}, status=status.HTTP_404_NOT_FOUND)
            
        except Exception as e:
            logger.exception("SecureReportDownloadView failed with an unexpected error.")
            return Response({"detail": f"An unexpected error occurred: {e}"}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


class ChatbotProxyView(APIView):
    permission_classes = [IsAuthenticated]
    def post(self, request, *args, **kwargs):
        if not GEMINI_API_KEY:
            return Response({'detail': 'Gemini API key not configured.'}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        url = GEMINI_URL_TEMPLATE.format(model=GEMINI_MODEL, key=GEMINI_API_KEY)
        try:
            resp = requests.post(url, json=request.data, headers={"Content-Type": "application/json"}, timeout=60)
            resp.raise_for_status()
            return Response(resp.json(), status=resp.status_code)
        except requests.exceptions.RequestException as e:
            logger.exception("Chatbot proxy request failed.")
            return Response({'detail': f'Chatbot proxy error: {e}'}, status=status.HTTP_502_BAD_GATEWAY)