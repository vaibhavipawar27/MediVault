from django.db import models
from django.contrib.auth.models import User
from django.utils import timezone # Add this import

class GameScore(models.Model):
    GAME_TYPES = [
        ('Word Scramble', 'Word Scramble'),
        ('Easy Crossword', 'Easy Crossword'),
        ('Medium Crossword', 'Medium Crossword'),
        ('Hard Crossword', 'Hard Crossword'),
    ]
    
    # Add a ForeignKey to link scores to a specific user
    user = models.ForeignKey(User, on_delete=models.CASCADE)
    game_type = models.CharField(max_length=50, choices=GAME_TYPES)
    xp = models.IntegerField()
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        db_table = 'game_scores'
        ordering = ['-created_at']
    
    def __str__(self):
        return f"{self.user.username} - {self.game_type}: {self.xp} XP"

class PlayerStats(models.Model):
    # Add a OneToOneField to link stats to a specific user
    user = models.OneToOneField(User, on_delete=models.CASCADE, primary_key=True)
    total_xp = models.IntegerField(default=0)
    games_played = models.IntegerField(default=0)
    current_streak = models.IntegerField(default=0)
    best_streak = models.IntegerField(default=0)
    # Corrected: Use default=timezone.now instead of auto_now_add
    created_at = models.DateTimeField(default=timezone.now) 
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        db_table = 'player_stats'
    
    def __str__(self):
        return f"{self.user.username}'s Stats"
