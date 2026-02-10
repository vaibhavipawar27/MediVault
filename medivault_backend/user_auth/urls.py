# medivault_backend/user_auth/urls.py

from django.urls import path
from .views import RegisterView # Only import RegisterView

urlpatterns = [
    path('', RegisterView.as_view(), name='register'), # The actual registration endpoint
]
