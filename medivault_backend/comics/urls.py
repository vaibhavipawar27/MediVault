# comics/urls.py
from django.urls import path
from . import views

urlpatterns = [
    path('weekly-comics/', views.weekly_comics, name='weekly_comics'),
]