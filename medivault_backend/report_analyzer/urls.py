from django.urls import path, re_path
from .views import (
    AnalyzeReportView, 
    ChatbotProxyView, 
    ReportListView, 
    GetAnalysisView, 
    GenerateDownloadTokenView,
    SecureReportDownloadView 
)

urlpatterns = [
    # Upload & analysis
    path("analyze_report/", AnalyzeReportView.as_view(), name="analyze_report"),
    path("analyze_report/get_analysis_by_id/", GetAnalysisView.as_view(), name="get_analysis_by_id"),

    # Report management
    path("reports/", ReportListView.as_view(), name="list_reports"),
    
    # Chat with Gemini
    path("chat_with_gemini/", ChatbotProxyView.as_view(), name="chat_with_gemini"),
    
    # Secure downloads
    path("generate_download_token/", GenerateDownloadTokenView.as_view(), name="generate_download_token"),
    # ⚡️ FIX: This regex pattern captures the token key and filename correctly.
    re_path(r'^download/(?P<token_key>[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})/(?P<filename>.*)/$',
            SecureReportDownloadView.as_view(),
            name="secure_report_download"),
]