from django.urls import path

from . import api, views

urlpatterns = [
    path("", views.dashboard, name="dashboard"),
    path("sites/", views.sites, name="sites"),
    path("sites/<int:site_id>/", views.site_detail, name="site_detail"),
    path("grids/", views.grids, name="grids"),
    path("issues/", views.issues, name="issues"),
    # JSON API
    path("api/filters/", api.filters, name="api_filters"),
    path("api/dashboard/", api.dashboard, name="api_dashboard"),
    path("api/sites/", api.sites, name="api_sites"),
    path("api/sites/<int:site_id>/", api.site_detail, name="api_site_detail"),
    path("api/grids/", api.grids, name="api_grids"),
    path("api/issues/", api.issues, name="api_issues"),
    path("api/issues/<int:pk>/", api.issue_detail, name="api_issue_detail"),
]
