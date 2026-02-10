from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from django.db.models import Sum
from .models import GameScore, PlayerStats
from .serializers import GameScoreSerializer, PlayerStatsSerializer, GlobalLeaderboardSerializer
from django.contrib.auth.models import User

# Make sure the user is authenticated before they can save a score
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def save_score(request):
    """Save a new game score for the authenticated user"""
    try:
        # Get the current authenticated user
        user = request.user
        game_type = request.data.get('gameType')
        xp = request.data.get('xp')
        
        # Save the score and link it to the user
        score = GameScore.objects.create(
            user=user,
            game_type=game_type,
            xp=xp
        )
        
        # Update player stats for the specific user
        stats, created = PlayerStats.objects.get_or_create(user=user)
        stats.total_xp += xp
        stats.games_played += 1
        stats.save()
        
        return Response({
            'success': True,
            'message': 'Score saved successfully',
            'score_id': score.id
        }, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        return Response({
            'success': False,
            'error': str(e)
        }, status=status.HTTP_400_BAD_REQUEST)

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_my_scores(request):
    """Get all scores for the authenticated user, grouped by game type"""
    try:
        # Get scores for the current user and group them by game type
        scores = GameScore.objects.filter(user=request.user).values('game_type').annotate(
            total_xp=Sum('xp')
        ).order_by('game_type')
        
        # Format for Flutter app
        game_scores = {
            'Word Scramble': 0,
            'Easy Crossword': 0,
            'Medium Crossword': 0,
            'Hard Crossword': 0,
            'Total': 0,
        }
        
        for score in scores:
            game_scores[score['game_type']] = score['total_xp']
        
        # Calculate total
        game_scores['Total'] = sum([v for k, v in game_scores.items() if k != 'Total'])
        
        return Response(game_scores, status=status.HTTP_200_OK)
        
    except Exception as e:
        return Response({
            'error': str(e)
        }, status=status.HTTP_400_BAD_REQUEST)

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_player_stats(request):
    """Get player statistics for the authenticated user"""
    try:
        # Get stats for the specific user
        stats, created = PlayerStats.objects.get_or_create(user=request.user)
        return Response({
            'total_xp': stats.total_xp,
            'games_played': stats.games_played,
            'current_streak': stats.current_streak,
            'best_streak': stats.best_streak,
        }, status=status.HTTP_200_OK)
        
    except Exception as e:
        return Response({
            'error': str(e)
        }, status=status.HTTP_400_BAD_REQUEST)

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_recent_scores(request):
    """Get recent game scores for the authenticated user"""
    try:
        # Get recent scores for the specific user
        recent_scores = GameScore.objects.filter(user=request.user).order_by('-created_at')[:20]
        serializer = GameScoreSerializer(recent_scores, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)
        
    except Exception as e:
        return Response({
            'error': str(e)
        }, status=status.HTTP_400_BAD_REQUEST)

# NEW: Global leaderboard view
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_global_leaderboard(request):
    """Get top player stats for the global leaderboard"""
    try:
        leaderboard_data = PlayerStats.objects.select_related('user').order_by('-total_xp')
        serializer = GlobalLeaderboardSerializer(leaderboard_data, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)
    except Exception as e:
        return Response({
            'error': str(e)
        }, status=status.HTTP_400_BAD_REQUEST)
