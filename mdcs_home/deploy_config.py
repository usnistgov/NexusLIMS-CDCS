"""Deployment settings of the NexusLIMS front end.

They are read from a ``nexuslims-deploy.toml`` file, the same format as the
NexusLIMS core's; the front end only reads the sections below, so one file can
serve both. The file is ``$NEXUSLIMS_CONFIG``, else ``nexuslims-deploy.toml``
in the project folder. Without a file, the site runs without any
organization-specific links. See ``nexuslims-deploy.example.toml``.
"""

import os
import tomllib
from pathlib import Path
from urllib.parse import urlparse

from django.core.exceptions import ImproperlyConfigured

FILE_NAME = "nexuslims-deploy.toml"

SECTIONS = {
    "site": (
        "documentation_url",
        "meta_author",
        "meta_description",
        "meta_keywords",
    ),
    "branding": (
        "header_css_url",
        "header_js_url",
        "footer_link_url",
        "footer_logo",
        "footer_logo_alt",
    ),
    "files": ("dataset_base_url", "preview_base_url"),
}
URL_KEYS = {
    "documentation_url",
    "header_css_url",
    "header_js_url",
    "footer_link_url",
    "dataset_base_url",
    "preview_base_url",
    "url",
}
MENUS = ("resources", "help")
LINK_KEYS = ("menu", "label", "url", "icon", "tour_title", "tour_text")


def config_path(base_dir):
    """Path of the settings file, or None if there is none."""
    explicit = os.environ.get("NEXUSLIMS_CONFIG")
    if explicit:
        return Path(explicit)
    default = Path(base_dir) / FILE_NAME
    return default if default.is_file() else None


def load(base_dir):
    """Read and check the front-end settings.

    Returns:
        dict: ``site``, ``branding`` and ``files`` (dicts of strings, "" when
        not set) and ``menu_links`` (list of dicts)
    """
    path = config_path(base_dir)
    data = {}
    if path is not None:
        try:
            with path.open("rb") as file:
                data = tomllib.load(file)
        except (OSError, tomllib.TOMLDecodeError) as exc:
            msg = f"Cannot read the NexusLIMS settings file {path}: {exc}"
            raise ImproperlyConfigured(msg) from exc

    settings = {
        section: _read_table(data.get(section, {}), keys, f"[{section}]")
        for section, keys in SECTIONS.items()
    }
    links = data.get("menu", {}).get("links", [])
    settings["menu_links"] = [
        _read_link(link, f"[[menu.links]] #{index}")
        for index, link in enumerate(links, start=1)
    ]
    return settings


def _read_table(table, keys, where):
    if not isinstance(table, dict):
        msg = f"NexusLIMS setting {where} must be a table"
        raise ImproperlyConfigured(msg)
    unknown = sorted(set(table) - set(keys))
    if unknown:
        msg = f"Unknown NexusLIMS settings in {where}: {', '.join(unknown)}"
        raise ImproperlyConfigured(msg)
    values = {}
    for key in keys:
        value = table.get(key, "")
        if not isinstance(value, str):
            msg = f"NexusLIMS setting {where} {key} must be a string"
            raise ImproperlyConfigured(msg)
        if key in URL_KEYS and value and urlparse(value).scheme not in ("http", "https"):
            msg = f"NexusLIMS setting {where} {key} must be an http(s) URL"
            raise ImproperlyConfigured(msg)
        values[key] = value
    return values


def _read_link(link, where):
    values = _read_table(link, LINK_KEYS, where)
    if not values["label"] or not values["url"]:
        msg = f"NexusLIMS setting {where} needs a label and a url"
        raise ImproperlyConfigured(msg)
    values["menu"] = values["menu"] or "resources"
    if values["menu"] not in MENUS:
        msg = f"NexusLIMS setting {where} menu must be one of {', '.join(MENUS)}"
        raise ImproperlyConfigured(msg)
    values["icon"] = values["icon"] or "link"
    return values
