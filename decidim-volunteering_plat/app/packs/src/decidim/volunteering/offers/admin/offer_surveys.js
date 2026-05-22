$(() => {
    const cloneSurveyModal = window.Decidim.currentDialogs['offer-survey-clone-modal'];
    const cloneSurveyForm = cloneSurveyModal.dialog.querySelector('form');
    const offersSelect = cloneSurveyForm.querySelector('[name="offer_survey_cloning[decidim_volunteering_offer_id]"]');
    const formAction = cloneSurveyForm.action;
    let surveyId = null;

    $(document).on('click', '.clone-survey', (e) => {
        surveyId = e.target.dataset.surveyId
        cloneSurveyForm.action = createFormActionUrl(offersSelect.firstElementChild.value, surveyId);
    })

    cloneSurveyModal.dialog.addEventListener('close.dialog', e => {
        offersSelect.value = offersSelect.firstElementChild.value;
        cloneSurveyForm.action = formAction;
        surveyId = null;
    })

    offersSelect.addEventListener('change', (e) => {
        cloneSurveyForm.action = createFormActionUrl(e.target.value, surveyId)
    })

    function createFormActionUrl(offerId, surveyId) {
        let url = formAction;

        if (offerId) {
            url = url.replace(':offer_id', offerId);
        }

        if (surveyId) {
            url = url.replace(':survey_id', surveyId);
        }

        return url;
    }
});
