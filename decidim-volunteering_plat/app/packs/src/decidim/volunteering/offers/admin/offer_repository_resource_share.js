class OfferRepositoryResourceShare {

    constructor() {
        this.initializeElements();
        this.bindEvents();
        this.initListeners();
    }

    init() {
        this.shareOptions.forEach(option => {
            if (option.value === 'task_team_share' && option.checked) {
                this.taskTeamsSelectContainer.classList.remove('hidden');
            }
            if (option.value === 'position_share' && option.checked) {
                this.positionsSelectContainer.classList.remove('hidden');
            }
            option.addEventListener('change', () => {
                if (option.value === 'task_team_share') {
                    this.taskTeamsSelectContainer.classList.toggle('hidden');
                    this.positionsSelectContainer.classList.add('hidden');
                } else if (option.value === 'position_share') {
                    this.positionsSelectContainer.classList.toggle('hidden');
                    this.taskTeamsSelectContainer.classList.add('hidden');
                } else {
                    this.taskTeamsSelectContainer.classList.add('hidden');
                    this.positionsSelectContainer.classList.add('hidden');
                }
            });
        });
    }

    initializeElements() {
        this.taskTeamsSelectContainer = document.getElementById('task-teams-select');
        this.positionsSelectContainer = document.getElementById('positions-select');
        this.catalogSelect = document.getElementById('catalog-select')
        this.taskTeamsSelect = this.taskTeamsSelectContainer.querySelector('select');
        this.positionsSelect = this.positionsSelectContainer.querySelector('select');
        this.shareOptionsContainer = document.getElementById('share-options-container');
        this.shareOptions = this.shareOptionsContainer.querySelectorAll('input[type="radio"]');
    }

    initListeners() {
        if (this.catalogSelect) {
            this.catalogSelect.addEventListener('change', this.catalogSelectChangeEventHandler);
        }
    }

    bindEvents() {
        this.catalogSelectChangeEventHandler = this.catalogSelectChangeEventHandler.bind(this);
    }

    catalogSelectChangeEventHandler() {
        this.shareOptionsContainer.classList.toggle('hidden', this.catalogSelect.value);
        this.clearSelectedShareOption();
    }

    clearSelectedShareOption() {
        this.shareOptions.forEach(input => input.checked = false);
        this.taskTeamsSelect._multipleSelect.uncheckAll();
        this.positionsSelect._multipleSelect.uncheckAll();
    }
}

export default function createOfferRepositoryResourceShare() {
    return new OfferRepositoryResourceShare();
}