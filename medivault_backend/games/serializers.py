from rest_framework import serializers
from .models import GameScore, PlayerStats
from django.contrib.auth.models import User # Import the User model

class GlobalLeaderboardSerializer(serializers.ModelSerializer):
    # This field correctly retrieves the username from the related User model
    user = serializers.CharField(source='user.username')

    class Meta:
        model = PlayerStats
        fields = ['user', 'total_xp', 'games_played', 'best_streak', 'updated_at']

class GameScoreSerializer(serializers.ModelSerializer):
    class Meta:
        model = GameScore
        fields = ['id', 'game_type', 'xp', 'created_at']

class PlayerStatsSerializer(serializers.ModelSerializer):
    class Meta:
        model = PlayerStats
        fields = ['total_xp', 'games_played', 'current_streak', 'best_streak', 'updated_at']
