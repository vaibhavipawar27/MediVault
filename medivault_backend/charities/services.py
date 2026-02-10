# charities/services.py
import os
import requests
import json

GOOGLE_API_KEY = os.environ.get("GOOGLE_MAPS_API_KEY")

def fetch_nearby_charities(latitude, longitude, radius=5000):
    url = "https://maps.googleapis.com/maps/api/place/nearbysearch/json"
    params = {
        'location': f'{latitude},{longitude}',
        'radius': radius,
        'type': 'charity',
        'keyword': 'health',
        'key': GOOGLE_API_KEY,
    }
    response = requests.get(url, params=params)
    if response.status_code == 200:
        return response.json().get('results', [])
    return []

def fetch_charity_details(place_id):
    url = "https://maps.googleapis.com/maps/api/place/details/json"
    params = {
        'place_id': place_id,
        'fields': 'name,formatted_address,formatted_phone_number,rating,website,opening_hours,review',
        'key': GOOGLE_API_KEY,
    }
    response = requests.get(url, params=params)
    if response.status_code == 200:
        return response.json().get('result', {})
    return {}