from django.urls import path

from .views import GeneralTriageView


urlpatterns = [
    path(
        "general/",
        GeneralTriageView.as_view(),
        name="general-triage",
    ),
]