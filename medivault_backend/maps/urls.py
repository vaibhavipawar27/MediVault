from django.urls import path
from . import views

urlpatterns = [
    path("nearby-places/", views.nearby_places, name="nearby_places"),
]
