NexusLIMS-CDCS
--------------

About this repository
+++++++++++++++++++++

This repository holds a fork of the `"Materials Data Curation System (MDCS)" <https://github.com/usnistgov/mdcs/>`_
that has been customized for use as part of the `NexusLIMS <https://github.com/usnistgov/NexusLIMS>`_ laboratory information management system (see the
`published manuscript <https://doi.org/10.1017/S1431927621000222>`_ for more details about NexusLIMS). This repository
contains the "front-end" system that gives users access to experimental XML records built by the 
`NexusLIMS back end <https://github.com/usnistgov/NexusLIMS>`_.

The software was developed by the National Institute of Standards and Technology (NIST), and the standard NIST license
and disclaimer apply (see the ``LICENSE.md`` file for details).

Nexus Data Orchestra
++++++++++++++++++++

This repository is part of the Nexus Data Orchestra project family.

See the project hub: `Nexus-Data-Orchestra-NDO <https://github.com/usnistgov/Nexus-Data-Orchestra-NDO>`_.

Updates
+++++++

In general, the NexusLIMS developers strive to keep this code up-to-date with the "upstream" version of
`MDCS <https://github.com/usnistgov/mdcs>`_, although it may lag behind by a version or two at times due to the
development effort required to integrate upstream changes.

Installation
++++++++++++

The application is built and deployed with the CDCS Docker setup
(`cdcs-docker <https://github.com/usnistgov/cdcs-docker>`_): its ``build/cdcs/Dockerfile`` builds the image from this
repository, placed at ``build/cdcs/nexuslims-cdcs``.

Values to customize
+++++++++++++++++++

Deployment-specific values are read from a ``nexuslims-deploy.toml`` file:
``$NEXUSLIMS_CONFIG``, or ``nexuslims-deploy.toml`` in the project folder. Copy
``nexuslims-deploy.example.toml`` and fill it in; the real file is not committed.
It uses the same format as the NexusLIMS back end's settings file, and the front
end reads only these sections:

- ``[site]``: documentation link, and the author, description and keywords of the
  pages
- ``[branding]``: header and footer CSS/JS (loaded when ``DISPLAY_NIST_HEADERS`` is
  on), and the footer logo and its link
- ``[files]``: ``dataset_base_url`` and ``preview_base_url``, passed to the XSLTs as
  the ``datasetBaseUrl`` and ``previewBaseUrl`` parameters; the ``location`` and
  ``preview`` paths of a record are appended to them
- ``[[menu.links]]``: links in the top menu (``resources`` or ``help``), each with
  an optional step in the home page tutorial

Without the file, the site runs without these links. Values that are still set in
the code:

+--------------------------------+-------------------------+-----------------------------------------------------------+
|                           File | Value to Change         | Notes                                                     |
+================================+=========================+===========================================================+
| ``xslt/*.xsl``                 | ``instr-color-          | Colors of the instrument badges, keyed by instrument ID   |
|                                | dictionary``            | and name. The detail and list stylesheets of v1 records   |
|                                |                         | and of the current schema (``nexus-record-*.xsl``) each   |
|                                |                         | have a copy.                                              |
|                                |                         | The stylesheets are uploaded to CDCS (staff admin) and    |
|                                |                         | linked to their template.                                 |
+--------------------------------+-------------------------+-----------------------------------------------------------+
| ``templates/theme/menu.html``  | ``#cdcs-menu-title``    | If you want to change the logo in the top menu bar,       |
|                                |                         | this is where you would do so                             |
+--------------------------------+-------------------------+-----------------------------------------------------------+
| ``templates/core_main_app/     | All the text            | This template page controls the text on the NexusLIMS     |
| user/homepage.html``           |                         | CDCS homepage, and so it should be customized to meet     |
|                                |                         | your deployment's specific needs. Likewise, you could     |
|                                |                         | change the NexusLIMS logo here to something more          |
|                                |                         | appropriate for your deployment.                          |
+--------------------------------+-------------------------+-----------------------------------------------------------+


