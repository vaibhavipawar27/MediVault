from django.urls import path
from . import views
from .views import get_my_scores, get_global_leaderboard

urlpatterns = [
    path('scores/', views.save_score, name='save_score'),
    path('scores/get/', get_my_scores, name='get_my_scores'),
    path('stats/', views.get_player_stats, name='get_player_stats'),
    path('recent/', views.get_recent_scores, name='get_recent_scores'),
    # The 'leaderboard/' path was removed to avoid confusion.
    path('global-leaderboard/', get_global_leaderboard, name='global_leaderboard'),
]
