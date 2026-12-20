from django.urls import path

from .views import (
    CHWAlertListView,
    CHWAlertReadView,
    CHWHighRiskCasesView,
)


urlpatterns = [
    path(
        "alerts/",
        CHWAlertListView.as_view(),
        name="chw-alert-list",
    ),

    path(
        "alerts/<int:pk>/read/",
        CHWAlertReadView.as_view(),
        name="chw-alert-read",
    ),

    path(
        "high-risk-cases/",
        CHWHighRiskCasesView.as_view(),
        name="chw-high-risk-cases",
    ),
]