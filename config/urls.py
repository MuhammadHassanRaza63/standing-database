from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.contrib.auth import views as auth_views
from django.urls import include, path

from apps.web.views import LandingLoginView

admin.site.site_header = "Standing Database administration"
admin.site.site_title = "Standing Database"
admin.site.index_title = "Master data and configuration"

urlpatterns = [
    path("admin/", admin.site.urls),
    path("login/", LandingLoginView.as_view(), name="login"),
    path("logout/", auth_views.LogoutView.as_view(), name="logout"),
    path("", include("apps.web.urls")),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
