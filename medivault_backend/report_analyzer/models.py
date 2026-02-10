from django.db import models
from django.contrib.auth import get_user_model
from datetime import timedelta
from django.utils import timezone
import uuid

User = get_user_model()

def user_directory_path(instance, filename):
    return 'user_{0}/{1}'.format(instance.user.id, filename)

def get_temp_token_expiry_time():
    # Token will be valid for 5 minutes
    return timezone.now() + timedelta(minutes=5)

class TemporaryToken(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE)
    report = models.ForeignKey('UserReport', on_delete=models.CASCADE)
    
    # ⚡️ This is the correct, robust definition for a UUID primary key
    key = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField(default=get_temp_token_expiry_time)

    def is_valid(self):
        return self.expires_at > timezone.now()

    def __str__(self):
        return f"Token for {self.user.username} - {self.report.filename}"

class UserReport(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(User, on_delete=models.CASCADE)
    file = models.FileField(upload_to=user_directory_path, null=True, blank=True)
    filename = models.CharField(max_length=255, blank=True, null=True)
    uploaded_at = models.DateTimeField(auto_now_add=True)
    has_analysis = models.BooleanField(default=False)
    analysis_data = models.JSONField(null=True, blank=True)
    raw_ocr_text = models.TextField(null=True, blank=True)
    
    def __str__(self):
        return self.filename