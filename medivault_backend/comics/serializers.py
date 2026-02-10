# comics/serializers.py
from rest_framework import serializers
from .models import WeeklyComic

class ComicSerializer(serializers.ModelSerializer):
    image_url = serializers.SerializerMethodField()

    class Meta:
        model = WeeklyComic
        # The fields sent to Flutter. You must include the name of the method field.
        fields = ['title', 'description', 'image_url', 'created_date']
        
    def get_image_url(self, obj):
        request = self.context.get("request")
        if obj.image:
            return request.build_absolute_uri(obj.image.url)
        return None