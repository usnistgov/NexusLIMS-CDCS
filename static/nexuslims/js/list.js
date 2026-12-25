// NexusLIMS record list (search results). The list stylesheets used to repeat
// this script inline in every result; it is now loaded once on every page
// (theme.html) and only acts on pages with a results container (#results).
// results.js triggers 'nexuslims:results-loaded' after inserting results.
$(function() {
    if (!document.getElementById('results')) {
        return;
    }
    // open a record by clicking anywhere on its result
    $(document).on('click', '.a-result', function() {
        window.location = $(this).find('a').attr('href');
        return false;
    });
    $(document).on('nexuslims:results-loaded', function() {
        showRecentRecords();
        $('[data-toggle="tooltip"]').tooltip(
            {container:'body'}); // toggle all tooltips with default

        // add IDs for use with intro.js
        $('.a-result').first().attr('id', 'example-record');
        $('input#id_keywords ~ ul').attr('id', 'search-field');
        $('.pagination-container').attr('id', 'pagination-container');
    });
    // the Tutorial menu link calls create_tour() (see menu_custom.js)
    window.create_tour = create_list_tour;

    $('#nx-instrument-filter-select')
        .val(currentInstrumentFilter())
        .on('change', function() {
            filterByInstrument(this.value);
        });
    $(document).on('click keydown', '.nx-instrument-badge', function(e) {
        if (e.type === 'keydown' && e.key !== 'Enter' && e.key !== ' ') {
            return;
        }
        e.preventDefault();
        e.stopPropagation();
        filterByInstrument($(this).attr('data-instrument'));
    });
});

var INSTRUMENT_OPERATOR = 'instrument:';
var RECENT_RECORD_DAYS = 3;

function showRecentRecords() {
    var since = Date.now() - RECENT_RECORD_DAYS * 24 * 60 * 60 * 1000;
    $('.nx-recent').each(function() {
        var built = Date.parse($(this).attr('data-built'));
        if (!isNaN(built) && built >= since) {
            $(this)
                .attr('title', 'Uploaded in the last ' + RECENT_RECORD_DAYS + ' days')
                .prop('hidden', false);
        }
    });
}

function currentInstrumentFilter() {
    var tags = ($('#id_keywords').val() || '').split(',');
    for (var i = 0; i < tags.length; i++) {
        var tag = tags[i].trim();
        if (tag.indexOf(INSTRUMENT_OPERATOR) === 0) {
            return tag.slice(INSTRUMENT_OPERATOR.length);
        }
    }
    return '';
}

function filterByInstrument(name) {
    var keywords = $('#id_keywords');
    if (!keywords.length) {
        return;
    }
    keywords.tagit('assignedTags').forEach(function(tag) {
        if (tag.indexOf(INSTRUMENT_OPERATOR) === 0) {
            keywords.tagit('removeTagByLabel', tag);
        }
    });
    if (name) {
        keywords.tagit('createTag', INSTRUMENT_OPERATOR + name);
    }
    $('#form_search').submit();
}

// Shepherd tutorial code
function create_list_tour() {
    var topScrollHandler = function(element){
        if (element) {
            var $element = $(element);
            var topOfElement = $element.offset().top;
            var heightOfElement = $element.height() + 75;
            $('html, body').animate({
                scrollTop: topOfElement - heightOfElement
            },{
                duration: 500
            });
        }
    };

    var list_tour = new Shepherd.Tour({
        useModalOverlay: true,
        defaultStepOptions: {
            when: { show() { showStepNumber() } },
            scrollTo: true,
            scrollToHandler: topScrollHandler
        }
    });

    showStepNumber = () => {
        $("<span style='font-size: small'></span>")
            .insertAfter('.shepherd-footer .btn-default')
            .html(`${list_tour.steps.indexOf(list_tour.currentStep) + 1}/${list_tour.steps.length}`);
    }

    end_button = {
        text: 'End',
        classes: 'btn btn-danger',
        action: list_tour.next,
        label: 'End'
    }

    next_button = {
        text: 'Next <i class="fa fa-arrow-right menu-fa"></i>',
        classes: 'btn btn-primary',
        action: list_tour.next,
        label: 'Next'
    }

    var back_button = (enabled) => {
        return {
            text: '<i class="fa fa-arrow-left menu-fa"></i> Back',
            classes: 'btn btn-default',
            disabled: (! enabled),
            action: list_tour.back,
            label: 'Back'}
    }

    list_tour.addStep({
        id: 'tut-welcome',
        title: 'This is the record explorer page',
        text: 'The <em>explore</em> page allows you to browse and search through the records contained in the NexusLIMS repository. Click <em>Next</em> for a brief tour of the features of this page. You can also use the keyboard arrow keys to navigate through the tutorial.',
        buttons: [
            back_button(false),
            next_button
        ],
    });

    list_tour.addStep({
        id: 'tut-search-field',
        title: 'The search bar',
        text: 'Use the search box to do a full-text search on all the records (can search by username, date, instrument, etc.). Leave the box empty to return all results from the database.',
        attachTo: {
            element: '#search-field',
            on: 'bottom'
        },
        buttons: [
            back_button(true),
            next_button
        ],
    });

    list_tour.addStep({
        id: 'tut-example-record',
        title: 'An example record listing',
        text: 'Each listing in the results area represents one record in the database and provides some basic summary information about the record\'s contents. Click anywhere on the listing to view the record details.',
        attachTo: {
            element: '#example-record',
            on: 'bottom'
        },
        scrollTo: false,
        buttons: [
            back_button(true),
            next_button
        ],
    });



    list_tour.addStep({
        id: 'tut-result-button-filter',
        title: 'Record sorting',
        text: 'By default, the records are sorted with the most recently added records first. Use this sort button to change the sorting order.',
        attachTo: {
            element: '#result-button-filter0',
            on: 'left'
        },
        scrollTo: false,
        buttons: [
            back_button(true),
            $('.pagination-container').length > 0 ? next_button : end_button
        ],
        modalOverlayOpeningPadding: 15,
        popperOptions: {
            modifiers: [{
                name: 'offset',
                options: {
                    offset: [0, 15]
                }
            }]
        }
    });

    if ( $('.pagination-container').length > 0 ) {
        list_tour.addStep({
            id: 'tut-pagination-container',
            title: 'Browsing many records',
            text: 'If your search returns more items than fit on one page, use the paging controls at the bottom to browse through the records',
            attachTo: {
                element: '#pagination-container',
                on: 'bottom'
            },
            when: { show() { showStepNumber() } },
            buttons: [
                back_button(true),
                end_button
            ]
        });
    }

    var scroll_to_start = function() {
        $('html, body').animate(
            {scrollTop: cur_pos}, 
            {duration: 500}
        );
    }

    let cur_pos = $(document).scrollTop();
    list_tour.on('complete', scroll_to_start)
    list_tour.on('cancel', scroll_to_start)
    list_tour.on('hide', scroll_to_start)
    $('.shepherd-modal-overlay-container').on('click', () => list_tour.cancel());
    list_tour.start()
}
