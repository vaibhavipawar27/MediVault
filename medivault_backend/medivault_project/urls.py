# medivault_project/urls.py

from django.contrib import admin
from django.urls import path, include, re_path
from rest_framework.authtoken.views import obtain_auth_token
from django.conf import settings
from django.conf.urls.static import static
from django.views.generic import TemplateView

urlpatterns = [
    path('accounts/', include('allauth.urls')),
    # Admin URL
    path('admin/', admin.site.urls),

    # API Authentication URLs
    path('api/register/', include('user_auth.urls')),
    path('api/login/', obtain_auth_token),

    # ⚡️ FIX: Correct the URL for the report_analyzer app
    path('api/', include('report_analyzer.urls')),

    # Include API URLs for all your other apps under a single /api/ prefix
    path('api/', include('games.urls')),
    path('api/', include('charities.urls')),
    path('api/comics/', include('comics.urls')),
    path('api/', include('maps.urls')),

    # 👇 Production/Development Catch-All
    re_path(r"^(?!api/).*$", TemplateView.as_view(template_name="web_/index.html")),
]

# 👇 ONLY FOR DEVELOPMENT: Serve media and static files
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
    urlpatterns += static(settings.STATIC_URL, document_root=settings.STATIC_ROOT)