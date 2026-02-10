# comics/admin.py
from django.contrib import admin
from .models import WeeklyComic, ComicStatus

@admin.register(WeeklyComic)
class WeeklyComicAdmin(admin.ModelAdmin):
    list_display = ("id", "title", "status", "created_date")   # ✅ removed 'author'
    list_filter = ("status", "created_date")                  # ✅ removed 'author'
    search_fields = ("title", "description")
    
    # This automatically sets the author to the logged-in user when a comic is created from the admin panel
    def save_model(self, request, obj, form, change):
        if not change: # Check if the object is new
            obj.author = request.user
        super().save_model(request, obj, form, change)