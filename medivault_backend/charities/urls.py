from django.urls import path
from . import views

urlpatterns = [
    path('nearby-charities/', views.nearby_charities, name='nearby_charities'),
    path('charity-details/<str:place_id>/', views.charity_details, name='charity_details'),
]
