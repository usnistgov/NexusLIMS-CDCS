// NexusLIMS record detail page (nexus-record-detail.xsl): dataset table,
// filters, preview gallery and the dataset panel. Runs after detail.js.
document.addEventListener('DOMContentLoaded', function () {
    var $ = window.jQuery;
    var table = document.getElementById('nx-datasets');
    if (!$ || !table) {
        return;
    }

    $(function () {
        var panelHost = document.createElement('div');
        var panel = document.getElementById('nx-panel');
        var backdrop = document.getElementById('nx-panel-backdrop');
        var metaBox = document.getElementById('nx-panel-meta');
        var search = document.getElementById('nx-panel-search');
        var rowsById = {};
        var filters = {group: null, ext: null};

        // the panel lives under body so no page container can clip or cover it
        panelHost.className = 'nx-page nx-panel-host';
        panelHost.appendChild(backdrop);
        panelHost.appendChild(panel);
        document.body.appendChild(panelHost);

        function decode(s) {
            try {
                return decodeURIComponent(s);
            } catch (e) {
                return s;
            }
        }

        // folders relative to the record's root folder (window.rootPath, set by detail.js)
        var root = window.rootPath || '/';
        $(table).find('.nx-folder').each(function () {
            var folder = $(this).text().trim() + '/';
            var rel = folder.indexOf(root) === 0 ? folder.slice(root.length) : folder;
            $(this).text(rel ? decode(rel) : '');
        });
        var rootLink = $('code#filelist-rootpath > a').first();
        if (rootLink.length) {
            $('#nx-root-path').append(
                document.createTextNode('Folder: '),
                $('<code>').append(rootLink.clone()
                    .removeAttr('download data-toggle data-placement title data-original-title')
                    .attr('target', '_blank'))
            );
        }

        var dt = $(table).DataTable({
            pageLength: 25,
            lengthMenu: [[25, 50, 100, -1], [25, 50, 100, 'All']],
            order: [],
            autoWidth: false,
            columnDefs: [{targets: [0, 5], orderable: false, searchable: false}],
            language: {
                search: '',
                searchPlaceholder: 'Search datasets',
                lengthMenu: 'Show _MENU_',
                info: '_START_–_END_ of _TOTAL_ datasets',
                infoEmpty: 'No datasets',
                infoFiltered: '(filtered from _MAX_)',
                zeroRecords: 'No matching datasets',
                paginate: {
                    previous: "<i class='fa fa-angle-double-left'></i>",
                    next: "<i class='fa fa-angle-double-right'></i>"
                }
            },
            dom: "<'row align-items-center'<'col-sm-7'f><'col-sm-5 text-right text-end'l>>t<'row align-items-center'<'col-sm-5'i><'col-sm-7'p>>"
        });
        dt.rows().nodes().each(function (tr) {
            rowsById[tr.getAttribute('data-ds')] = tr;
        });

        // ---------- filter chips (dataset group and file extension) ----------
        $.fn.dataTable.ext.search.push(function (settings, data, index) {
            if (settings.nTable !== table) {
                return true;
            }
            var tr = settings.aoData[index].nTr;
            return (!filters.group || tr.getAttribute('data-group') === filters.group) &&
                (!filters.ext || tr.getAttribute('data-ext') === filters.ext);
        });

        function countBy(attr) {
            var counts = {};
            dt.rows().nodes().each(function (tr) {
                var v = tr.getAttribute(attr);
                counts[v] = (counts[v] || 0) + 1;
            });
            return counts;
        }

        function addFilterRow(label, key, counts) {
            var values = Object.keys(counts).sort();
            if (values.length < 2) {
                return;
            }
            var box = $('#nx-filters');
            box.append($('<span class="nx-filter-label">').text(label));
            values.forEach(function (v) {
                $('<button type="button" class="nx-filter">')
                    .attr('data-key', key)
                    .attr('data-value', v)
                    .text(v)
                    .append($('<span class="nx-filter-n">').text(counts[v]))
                    .appendTo(box);
            });
        }
        addFilterRow('Group', 'group', countBy('data-group'));
        addFilterRow('File type', 'ext', countBy('data-ext'));

        $('#nx-filters').on('click', 'button.nx-filter', function () {
            var key = this.getAttribute('data-key');
            var value = this.getAttribute('data-value');
            filters[key] = filters[key] === value ? null : value;
            $('#nx-filters button.nx-filter[data-key="' + key + '"]').each(function () {
                $(this).toggleClass('active', this.getAttribute('data-value') === filters[key]);
            });
            dt.draw();
        });

        // ---------- preview gallery ----------
        var gallery = document.querySelector('.nx-gallery');
        if (gallery) {
            var PAGE = 50;
            var tiles = Array.prototype.slice.call(gallery.querySelectorAll('.nx-thumb'));
            var tileExt = tiles.map(function (tile) {
                var tr = rowsById[tile.getAttribute('data-ds')];
                return tr ? tr.getAttribute('data-ext') : '';
            });
            var previewExt = null;
            var page = 0;
            var section = gallery.closest('section') || gallery;
            var pager = $('<nav class="nx-preview-pager" aria-label="Preview pages">').insertAfter(gallery);
            var range = $('<span class="nx-preview-range">').appendTo(pager);
            var prev = $('<button type="button" class="nx-pg nx-preview-prev">')
                .html('<i class="fas fa-angle-left"></i> Previous');
            var numbers = $('<span class="nx-pg-numbers">');
            var next = $('<button type="button" class="nx-pg nx-preview-next">')
                .html('Next <i class="fas fa-angle-right"></i>');
            $('<div class="nx-pg-controls">').append(prev, numbers, next).appendTo(pager);

            var pageList = function (pages) {
                var list = [];
                var i;
                if (pages <= 7) {
                    for (i = 0; i < pages; i++) {
                        list.push(i);
                    }
                    return list;
                }
                var start = Math.max(1, Math.min(page - 1, pages - 5));
                var end = Math.min(pages - 2, Math.max(page + 1, 4));
                if (start === 2) {
                    start = 1;
                }
                if (end === pages - 3) {
                    end = pages - 2;
                }
                list.push(0);
                if (start > 1) {
                    list.push(null);
                }
                for (i = start; i <= end; i++) {
                    list.push(i);
                }
                if (end < pages - 2) {
                    list.push(null);
                }
                list.push(pages - 1);
                return list;
            };

            var showPreviews = function (p) {
                var matching = tiles.filter(function (tile, i) {
                    return !previewExt || tileExt[i] === previewExt;
                });
                var pages = Math.max(Math.ceil(matching.length / PAGE), 1);
                page = Math.min(Math.max(p, 0), pages - 1);
                var first = page * PAGE;
                var last = Math.min(first + PAGE, matching.length);
                tiles.forEach(function (tile) {
                    tile.classList.add('nx-off');
                });
                matching.slice(first, last).forEach(function (tile) {
                    tile.classList.remove('nx-off');
                    var img = tile.querySelector('img[data-src]');
                    if (img) {
                        img.src = img.getAttribute('data-src');
                        img.removeAttribute('data-src');
                    }
                });
                pager.toggle(pages > 1);
                range.text((first + 1) + '–' + last + ' of ' + matching.length + ' previews');
                prev.prop('disabled', page === 0);
                next.prop('disabled', page >= pages - 1);
                numbers.empty();
                pageList(pages).forEach(function (i) {
                    if (i === null) {
                        numbers.append($('<span class="nx-pg-gap" aria-hidden="true">').text('…'));
                        return;
                    }
                    $('<button type="button" class="nx-pg nx-pg-num">')
                        .text(i + 1)
                        .attr('data-page', i)
                        .attr('aria-label', 'Page ' + (i + 1))
                        .attr('aria-current', i === page ? 'page' : null)
                        .toggleClass('active', i === page)
                        .appendTo(numbers);
                });
            };

            var goToPage = function (p) {
                showPreviews(p);
                if (section.getBoundingClientRect().top < 0) {
                    section.scrollIntoView();
                }
            };
            prev.on('click', function () {
                goToPage(page - 1);
            });
            next.on('click', function () {
                goToPage(page + 1);
            });
            numbers.on('click', 'button.nx-pg-num', function () {
                goToPage(Number(this.getAttribute('data-page')));
            });

            var extCounts = {};
            tileExt.forEach(function (ext) {
                extCounts[ext] = (extCounts[ext] || 0) + 1;
            });
            var exts = Object.keys(extCounts).sort();
            if (exts.length > 1) {
                var box = $('<div class="nx-filters nx-preview-filters">').insertBefore(gallery);
                box.append($('<span class="nx-filter-label">').text('File type'));
                exts.forEach(function (ext) {
                    $('<button type="button" class="nx-filter">')
                        .attr('data-value', ext)
                        .text(ext || '(none)')
                        .append($('<span class="nx-filter-n">').text(extCounts[ext]))
                        .appendTo(box);
                });
                box.on('click', 'button.nx-filter', function () {
                    var value = this.getAttribute('data-value');
                    previewExt = previewExt === value ? null : value;
                    box.find('button.nx-filter').each(function () {
                        $(this).toggleClass('active', this.getAttribute('data-value') === previewExt);
                    });
                    showPreviews(0);
                });
            }
            gallery.classList.add('nx-paged');
            showPreviews(0);
        }

        // ---------- dataset panel ----------
        function openDataset(id) {
            var src = document.getElementById(id + '-ds');
            if (!src) {
                return;
            }
            var img = document.getElementById('nx-panel-img');
            var preview = src.getAttribute('data-preview');
            var row = rowsById[id];
            var folder = row ? $(row).find('.nx-folder').text() : '';

            $('#nx-panel-title').text(src.getAttribute('data-name'));
            if (preview) {
                img.src = preview;
                img.hidden = false;
            } else {
                img.removeAttribute('src');
                img.hidden = true;
            }
            $('#nx-panel-facts').empty()
                .append($('<div>').text(src.getAttribute('data-facts')))
                .append(folder ? $('<div class="nx-panel-folder">').text('Folder: ' + folder) : null);
            $('#nx-panel-dl').attr('href', src.getAttribute('data-download'));
            $('#nx-panel-json').attr('href', src.getAttribute('data-json'));

            search.value = '';
            metaBox.innerHTML = '';
            var meta = src.querySelector('table.nx-meta-table');
            if (!meta) {
                $(metaBox).append($('<div class="nx-meta-empty">')
                    .text('This record has too many datasets to show metadata here; open "Metadata (JSON)".'));
                $(search).hide();
            } else if (!meta.rows.length) {
                $(metaBox).append($('<div class="nx-meta-empty">').text('No metadata was extracted from this file.'));
                $(search).hide();
            } else {
                metaBox.appendChild(meta.cloneNode(true));
                $(search).toggle(meta.rows.length > 8);
            }

            panel.setAttribute('aria-hidden', 'false');
            panelHost.classList.add('nx-panel-open');
            document.body.classList.add('nx-panel-lock');
            panel.querySelector('.nx-panel-close').focus();
        }

        function closeDataset() {
            if (!panelHost.classList.contains('nx-panel-open')) {
                return;
            }
            panelHost.classList.remove('nx-panel-open');
            panel.setAttribute('aria-hidden', 'true');
            document.body.classList.remove('nx-panel-lock');
        }

        document.addEventListener('click', function (e) {
            var opener = e.target.closest('.nx-open');
            if (opener) {
                e.preventDefault();
                openDataset(opener.getAttribute('data-ds'));
                return;
            }
            var tr = e.target.closest('#nx-datasets tbody tr[data-ds]');
            if (tr && !e.target.closest('a, button')) {
                openDataset(tr.getAttribute('data-ds'));
            }
        });
        backdrop.addEventListener('click', closeDataset);
        panel.querySelector('.nx-panel-close').addEventListener('click', closeDataset);
        document.addEventListener('keydown', function (e) {
            if (e.key === 'Escape') {
                closeDataset();
            }
        });

        search.addEventListener('input', function () {
            var term = search.value.trim().toLowerCase();
            $(metaBox).find('tr').each(function () {
                this.style.display = !term || this.textContent.toLowerCase().indexOf(term) !== -1 ? '' : 'none';
            });
        });

        // ---------- "Top" button ----------
        var topBtn = document.getElementById('to-top-btn');
        var footer = document.getElementById('footer');
        if (topBtn && footer) {
            var placeTopButton = function () {
                var overlap = window.innerHeight - footer.getBoundingClientRect().top;
                topBtn.style.bottom = (24 + Math.max(overlap, 0)) + 'px';
            };
            window.addEventListener('scroll', placeTopButton, {passive: true});
            window.addEventListener('resize', placeTopButton);
            placeTopButton();
        }
    });
});
