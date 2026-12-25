""" Menu configuration for mdcs. The following menus are displayed:

  * No dropdown menu

    * Home
    * Data Curation

  * Data Exploration menu

    * Search by Keyword
    * Build a Custom Query

  * Composer menu

    * Create New Template
    * My Templates
    * My Types

  * Dashboard menu

    * My Workspaces
    * My Records
    * My Forms
    * My Files
    * My Queries

  * Help menu

    * API Documentation
    * Contact
    * Help
"""

from django.conf import settings
from django.urls import reverse

from menu import Menu, MenuItem

from core_main_app.utils.labels import get_form_label, get_data_label


def add_configured_links(menu):
    """Add the [[menu.links]] of nexuslims-deploy.toml that belong to a menu."""
    for link in settings.NEXUSLIMS_DEPLOY["menu_links"]:
        if link["menu"] == menu:
            Menu.add_item(
                menu,
                MenuItem(link["label"], link["url"], icon=link["icon"], iconClass="fas"),
            )


Menu.add_item(
    "record_search",
    MenuItem("Browse and Search Records",
             reverse("core_explore_keyword_app_search"),
             icon="search",
             iconClass="fas")
)

add_configured_links("resources")


Menu.items["dashboard"] = []
Menu.add_item(
    "dashboard",
    MenuItem(
        "My Workspaces",
        reverse("core_dashboard_workspaces"),
        icon="folder-open",
    ),
)

Menu.add_item(
    "dashboard",
    MenuItem(
        "My {0}s".format(get_data_label().title()),
        reverse("core_dashboard_records"),
        icon="file-alt",
    ),
)

Menu.add_item(
    "dashboard",
    MenuItem(
        "My {0}s".format(get_form_label().title()),
        reverse("core_dashboard_forms"),
        icon="file-alt",
    ),
)

Menu.add_item(
    "dashboard",
    MenuItem("My Files", reverse("core_dashboard_files"), icon="file"),
)

Menu.add_item(
    "dashboard",
    MenuItem("My Queries", reverse("core_dashboard_queries"), icon="search"),
)


if settings.DOCUMENTATION_LINK:
    Menu.add_item(
        "help", MenuItem("NexusLIMS Documentation",
                         settings.DOCUMENTATION_LINK,
                         icon="book",
                         iconClass="fas")
    )

add_configured_links("help")

Menu.add_item(
    "help", MenuItem("API Documentation", reverse("swagger_view"), icon="cogs", iconClass="fas")
)

Menu.add_item(
    "help", MenuItem("Tutorial", "#", icon="question-circle", iconClass="fas")
)
