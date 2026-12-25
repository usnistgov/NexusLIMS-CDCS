import logging
from urllib.parse import urlencode

from django.conf import settings
from django.shortcuts import redirect, render
from django.urls import reverse

from core_main_app.access_control.exceptions import AccessControlError
from core_main_app.components.template_version_manager.api import (
    get_global_version_managers,
)
from core_main_app.utils.rendering import render as core_render
from core_main_app.views.user.views import custom_login

logger = logging.getLogger(__name__)


def login(request):
    """Go straight to single sign-on; other cases use the CDCS login view."""
    if request.method == "GET" and not request.user.is_authenticated:
        url = reverse("core_main_app_saml2_login")
        if request.GET.get("next"):
            url += "?" + urlencode({"next": request.GET["next"]})
        return redirect(url)
    return custom_login(request)


def saml2_failure(request, exception=None, status=403, **kwargs):
    """Show the login page with an error when single sign-on fails."""
    logger.warning("Single sign-on failed: %s", exception)
    response = core_render(
        request,
        "core_main_app/user/login/main.html",
        assets={"css": ["core_main_app/user/css/login.css"]},
        context={
            "page_title": "Login",
            "with_website_features": "core_website_app" in settings.INSTALLED_APPS,
            "sso_failed": True,
        },
    )
    response.status_code = status
    return response


def template_list(request):
    """Display the last HOMEPAGE_NB_LAST_TEMPLATES templates.
    Args:
        request:

    Returns:

    """
    try:
        templates = [
            version_manager
            for version_manager in get_global_version_managers(request=request)
            if not version_manager.is_disabled
        ][: settings.HOMEPAGE_NB_LAST_TEMPLATES]
    except AccessControlError:
        templates = []
        logger.warning("Access Forbidden: unable to get template list.")
    context = {"templates": templates}
    return render(request, "mdcs_home/template_list.html", context)


def tiles(request):
    """

    :param request:
    :return:
    """
    from django.conf import settings

    installed_apps = settings.INSTALLED_APPS

    context = {"tiles": []}

    if "core_curate_app" in installed_apps:
        curate_tile = {
            "logo": "fa-edit",
            "link": reverse("core_curate_index"),
            "title": "Curate your Materials Data",
            "text": "Click here to select a form template and then fill out the corresponding form.",
            "id": "app-curate",
        }

        # context["tiles"].append(curate_tile)

    if "core_explore_example_app" in installed_apps:
        explore_example_tile = {
            "logo": "fa-flask",
            "link": reverse("core_explore_example_index"),
            "title": "Build your own queries",
            "text": "Click here to search for Materials Data in the repository using flexible queries.",
            "id": "app_explore",
        }

        # context["tiles"].append(explore_example_tile)

    if "core_explore_keyword_app" in installed_apps:
        explore_keywords_tile = {
            "logo": "fa-search",
            "link": reverse("core_explore_keyword_app_search"),
            "title": "Browse and Search Microscopy Records",
            "text": "Click here to explore the NexusLIMS record repository",
            "id": "app_search"
        }

        context["tiles"].append(explore_keywords_tile)


    return render(request, "mdcs_home/tiles.html", context)
