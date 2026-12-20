from django.urls import path

from .views import AdminSummaryView


urlpatterns = [
    path(
        "summary/",
        AdminSummaryView.as_view(),
        name="admin-summary",
    ),
]