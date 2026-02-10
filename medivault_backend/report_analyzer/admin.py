# medivault_backend/report_analyzer/admin.py

from django.contrib import admin
from .models import UserReport

@admin.register(UserReport)
class UserReportAdmin(admin.ModelAdmin):
    list_display = ('filename', 'user', 'uploaded_at')
    list_filter = ('user', 'uploaded_at')
    search_fields = ('filename', 'user__username')
    readonly_fields = ('uploaded_at',)
