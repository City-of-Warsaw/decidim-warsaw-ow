export class RegistrationFormPreview {

    dynamicFieldsContainer = document.getElementById('form-creator-fields');

    questionnairePreviewModalCloseBtn = document.getElementById('questionnaire-preview-modal-close-btn');

    constructor(container) {
        this.container = container;
        this.bindEvents();
    }

    bindEvents() {
        if (this.questionnairePreviewModalCloseBtn) {
            this.questionnairePreviewModalCloseBtn.addEventListener('click', this.hideQuestionnairePreviewModal)
        }   
    }

    cleanUpContainer() {
        while (this.dynamicFieldsContainer.firstChild) {
            this.dynamicFieldsContainer.removeChild(this.dynamicFieldsContainer.firstChild);
        }
    }

    update() {
        this.cleanUpContainer();
        this.buildPreview();
        this.setAdditionalInstructionsVisibility();
    }

    buildPreview() {
        const questions = this.getQuestionnaireQuestions();
        questions.forEach(question => {
            const questionGroup = this.buildQuestion(question);

            if (questionGroup) {
                this.dynamicFieldsContainer.appendChild(questionGroup);
            }
        })
    }

    buildQuestion(question) {
        const questionTypeElement = question.querySelector('[data-field-type]');
        const questionTitleElement = question.querySelector(`[name*="body_${document.documentElement.lang}"]`);
        const questionDescriptionElement = question.querySelector(`[name*="description_${document.documentElement.lang}"]`);
        const questionType = questionTypeElement.dataset.fieldType;
        const questionGroupRow = this.createQuestionGroup();
        const questionTitle = this.createQuestionTitle(questionTitleElement.value);

        const controls = [];
        controls.push(questionTitle);

        if (questionDescriptionElement) {
            controls.push(this.createQuestionAdditionalText(questionDescriptionElement.value));
        }

        if (questionType === 'short_response') {
            controls.push(this.createShortText())
        } else if (questionType === 'long_response') {
            controls.push(this.createLongText())
        } else if (questionType === 'single_option') {
            const inputs = question.querySelectorAll(
                    `.questionnaire-question-answer-options [name*="body_${document.documentElement.lang}"]`);
            inputs.forEach(input => controls.push(this.createRadioButton(input.value)))
        } else if (questionType === 'multiple_option') {
            const inputs = question.querySelectorAll(
                    `.questionnaire-question-answer-options [name*="body_${document.documentElement.lang}"]`);
            inputs.forEach(input => controls.push(this.createCheckbox(input.value)))
        } else if (questionType === 'file') {
            controls.push(this.createFileUpload())
        }

        controls.forEach(control => questionGroupRow.appendChild(control));

        return questionGroupRow;
    }

    createFileUpload() {
        const control = document.createElement('input');
        control.type = 'file';
        return control;
    }

    createShortText() {
        const control = document.createElement('input');
        control.classList.add('border', 'border-neutral-400', 'bg-[#F9F9FA]', 'rounded', 'text-[#6A6B75]', 'px-4', 'py-2', 'mt-2');
        return control;
    }

    createLongText() {
        const control = document.createElement('textarea');
        control.classList.add('border', 'border-neutral-400', 'bg-[#F9F9FA]', 'rounded', 'text-[#6A6B75]', 'px-4', 'py-2', 'mt-2');
        return control;
    }

    createRadioButton(label) {
        const labelElement = this.createLabel(label);
        const control = document.createElement('input');
        control.type = 'radio';
        control.classList.add('mr-2');
        this.wrapWithLabel(control, labelElement);
        return labelElement;
    }

    createCheckbox(label) {
        const labelElement = this.createLabel(label);
        const control = document.createElement('input');
        control.type = 'checkbox';
        control.classList.add('mr-2');
        this.wrapWithLabel(control, labelElement);
        return labelElement;
    }

    createLabel(value) {
        const element = document.createElement('label');
        element.innerHTML = value;
        return element;
    }

    createQuestionGroup() {
        const element = document.createElement('div');
        element.classList.add('form-group', 'grid', 'mb-4');
        return element;
    }

    createQuestionTitle(value) {
        const element = document.createElement('p');
        element.classList.add('question__title');
        element.innerText = value;
        return element;
    }

    createQuestionAdditionalText(value) {
        const descriptionContent = document.createElement('p');
        descriptionContent.innerHTML = value;
        descriptionContent.classList.add('question__information-text', 'text-sm')
        return descriptionContent
    }

    getQuestionnaireQuestions() {
        return [...this.container.querySelectorAll('.questionnaire-question')].filter(element => !element.classList.contains('hidden'));
    }

    setAdditionalInstructionsVisibility() {
        const questions = this.getQuestionnaireQuestions();
        this.dynamicFieldsContainer.parentNode.classList.toggle('hidden', questions.length === 0);
    }

    wrapWithLabel(control, label) {
        label.insertBefore(control, label.firstChild);
    }

    hideQuestionnairePreviewModal(event) {
        const modal = event.target.closest('.modal').parentNode;
        Decidim.currentDialogs[modal.id].close();
    }
}

export function createRegistrationFormPreview(container) {
    return new RegistrationFormPreview(container);
}
