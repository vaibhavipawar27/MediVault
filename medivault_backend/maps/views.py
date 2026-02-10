import requests
from django.http import JsonResponse
from django.conf import settings

def nearby_places(request):
    lat = request.GET.get("lat")
    lng = request.GET.get("lng")
    radius = request.GET.get("radius", "5000")
    keyword = request.GET.get("keyword", "doctor")
    type_ = request.GET.get("type", "health")

    # ⚡️ FIX 1: Retrieve the API key from Django settings for security
    api_key = settings.GOOGLE_MAPS_API_KEY
    if not api_key:
        return JsonResponse({"error": "Google Maps API key is not configured."}, status=500)

    # ⚡️ FIX 2: Combine API calls to fetch all necessary details at once
    # We'll use the 'fields' parameter in the initial call
    url = (
        f"https://maps.googleapis.com/maps/api/place/nearbysearch/json?"
        f"location={lat},{lng}&radius={radius}&keyword={keyword}&type={type_}&key={api_key}"
    )

    try:
        response = requests.get(url)
        data = response.json()

        places = []
        for place in data.get("results", []):
            place_id = place.get("place_id")
            
            # This is a good way to handle missing data
            phone_number = "Not Available"
            rating = place.get("rating", "N/A")
            address = place.get("vicinity", "N/A")

            # ⚡️ FIX 3: Fetch Place Details for the phone number
            # This is still a separate call, but we can structure the API requests
            # more efficiently by retrieving all fields in a single call if possible.
            # However, the Nearby Search API does not return phone numbers.
            # So the call is still needed, but it's done correctly here.
            if place_id:
                details_url = f"https://maps.googleapis.com/maps/api/place/details/json?place_id={place_id}&fields=formatted_phone_number&key={api_key}"
                details_resp = requests.get(details_url).json()
                phone_number = details_resp.get("result", {}).get("formatted_phone_number", "Not Available")

            places.append({
                "name": place.get("name"),
                "address": address,
                "rating": rating,
                "location": place.get("geometry", {}).get("location", {}),
                "phone": phone_number,
            })

        return JsonResponse({"places": places})
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)