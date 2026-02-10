from rest_framework.decorators import api_view
from rest_framework.response import Response
from .models import WeeklyComic, ComicStatus
from .serializers import ComicSerializer

@api_view(['GET'])
def weekly_comics(request):
    """
    Returns a list of all APPROVED comics with a full image URL.
    """
    comics = WeeklyComic.objects.filter(status=ComicStatus.APPROVED).order_by('-created_date')
    # ⚡️ Pass the 'request' object to the serializer context
    serializer = ComicSerializer(comics, many=True, context={'request': request})
    return Response(serializer.data)