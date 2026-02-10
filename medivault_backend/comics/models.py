# comics/models.py
from django.db import models
from django.contrib.auth.models import User

class ComicStatus(models.TextChoices):
    PENDING = 'PENDING', 'Pending Approval'
    APPROVED = 'APPROVED', 'Approved'
    REJECTED = 'REJECTED', 'Rejected'

class WeeklyComic(models.Model):
    title = models.CharField(max_length=255)
    description = models.TextField()
    image = models.ImageField(upload_to='comics') # Use ImageField for file uploads
    created_date = models.DateTimeField(auto_now_add=True)
    author = models.ForeignKey(User, on_delete=models.CASCADE, null=True, blank=True)
    status = models.CharField(
        max_length=20,
        choices=ComicStatus.choices,
        default=ComicStatus.PENDING,
    )
    
    def __str__(self):
        return self.title