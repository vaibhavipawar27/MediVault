# medivault_backend/user_auth/views.py

from rest_framework import status
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework.authtoken.models import Token
from django.contrib.auth.models import User # Ensure Django's built-in User model is imported
from rest_framework.permissions import AllowAny
import requests
from django.contrib.auth import get_user_model
from django.conf import settings
from django.db import transaction


class RegisterView(APIView):
    permission_classes = [AllowAny] # Allow anyone to register

    def post(self, request):
        username = request.data.get('username')
        password = request.data.get('password')

        if not username or not password:
            return Response({'detail': 'Username and password are required.'}, status=status.HTTP_400_BAD_REQUEST)

        if User.objects.filter(username=username).exists():
            return Response({'detail': 'Username already exists.'}, status=status.HTTP_400_BAD_REQUEST)

        user = User.objects.create_user(username=username, password=password)
        Token.objects.create(user=user) # Automatically create a token for the new user
        return Response({'detail': 'User registered successfully.'}, status=status.HTTP_201_CREATED)
