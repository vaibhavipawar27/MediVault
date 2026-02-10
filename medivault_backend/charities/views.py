# charities/views.py
import requests
import json
import os

from rest_framework.response import Response
from rest_framework.decorators import api_view

# Ensure this is set with your actual key
GOOGLE_PLACES_API_KEY = os.environ.get('GOOGLE_MAPS_API_KEY') or "AIzaSyCbAxjMhcUFz11Asy9Sgf57oO3MvOYqK6A"

@api_view(['GET'])
def nearby_charities(request):
    latitude = request.query_params.get('lat')
    longitude = request.query_params.get('lon')
    if not latitude or not longitude:
        return Response({"detail": "Latitude and longitude are required."}, status=400)
    
    url = "https://maps.googleapis.com/maps/api/place/nearbysearch/json"
    params = {
        'location': f'{latitude},{longitude}',
        'radius': '5000',
        'keyword': 'health charity OR ngo OR foundation',
        'key': GOOGLE_PLACES_API_KEY,
    }

    response = requests.get(url, params=params)
    data = response.json()
    results = data.get("results", [])

    charities = []
    for place in results:
        charities.append({
            "name": place.get("name"),
            "address": place.get("vicinity"),
            "rating": place.get("rating"),
            "place_id": place.get("place_id"),
        })

    return Response({"charities": charities})


@api_view(['GET'])
def charity_details(request, place_id):
    url = "https://maps.googleapis.com/maps/api/place/details/json"
    
    params = {
        'place_id': place_id,
        'fields': 'name,formatted_address,formatted_phone_number,website,rating,opening_hours,review',
        'key': GOOGLE_PLACES_API_KEY,
    }

    response = requests.get(url, params=params)
    data = response.json()
    result = data.get("result", {})

    return Response({
        "name": result.get("name"),
        "address": result.get("formatted_address"),
        "phone": result.get("formatted_phone_number"),
        "rating": result.get("rating"),
        "website": result.get("website"),
        "opening_hours": result.get("opening_hours", {}).get("weekday_text"),
        "reviews": result.get("reviews", []),
    })