$(() => {
    console.log("event_participant_details");
    
    const participantDataButton = document.getElementById("participant-data");
    const registrationFormButton = document.getElementById("registration-form");

    const participantDataTab = document.getElementById("participant-data-tab");
    const registrationFormTab = document.getElementById("registration-form-tab");

    if (participantDataButton) {
        participantDataButton.addEventListener("click", () => {
            participantDataButton.classList.add("border-b-2", "border-primary-800");
            if (registrationFormButton) {
                registrationFormButton.classList.remove("border-b-2", "border-primary-800");
            }

            participantDataTab.classList.remove("hidden");
            if (registrationFormTab) {
                registrationFormTab.classList.add("hidden");
            }
        });
    }

    if (registrationFormButton) {
        registrationFormButton.addEventListener("click", () => {
            registrationFormButton.classList.add("border-b-2", "border-primary-800");
            participantDataButton.classList.remove("border-b-2", "border-primary-800");

            registrationFormTab.classList.remove("hidden");
            participantDataTab.classList.add("hidden");
        });
    }
});
