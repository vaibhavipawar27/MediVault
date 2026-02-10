# charities/models.py
from django.db import models

class Charity(models.Model):
    place_id = models.CharField(max_length=255, unique=True, db_index=True)
    name = models.CharField(max_length=255)
    address = models.CharField(max_length=255, null=True, blank=True)
    phone = models.CharField(max_length=50, null=True, blank=True)
    rating = models.FloatField(null=True, blank=True)
    website = models.URLField(null=True, blank=True)
    opening_hours = models.JSONField(null=True, blank=True)
    
    def __str__(self):
        return self.name