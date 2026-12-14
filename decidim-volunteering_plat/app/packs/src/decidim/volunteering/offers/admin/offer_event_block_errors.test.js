import { scopeAccountFormErrors } from "src/decidim/volunteering/account/form_errors";
import { linkBlockFieldError } from "./offer_event_block_errors";

function visibleMessages(formValidator, input, failedValidatorNames) {
    return formValidator.findFormErrorElements(input, failedValidatorNames).map((errorElement) => errorElement.textContent);
}

describe("offer event block field errors", () => {
    it("keeps the validator name when the message is linked to an input", () => {
        const source = document.createElement("span");
        source.className = "form-error";
        source.setAttribute("data-form-error-on", "event_block_overlap");
        source.textContent = "Bloki wydarzeń nie mogą się pokrywać";
        const input = document.createElement("input");
        input.id = "block_start_at_time";

        const linked = linkBlockFieldError(source, input);

        expect(linked.getAttribute("data-form-error-on")).toBe("event_block_overlap");
        expect(linked.getAttribute("data-form-error-for")).toBe("block_start_at_time");
    });

    it("shows the overlap message only when blocks overlap", () => {
        const form = document.createElement("form");
        form.innerHTML = `
            <div>
                <input id="block_start_at_time" required />
                <span class="form-error" data-form-error-for="block_start_at_time" data-form-error-on="required">W tym polu wystąpił błąd</span>
                <span class="form-error" data-form-error-for="block_start_at_time" data-form-error-on="event_block_overlap">Bloki wydarzeń nie mogą się pokrywać</span>
                <span class="form-error" data-form-error-for="block_start_at_time" data-form-error-on="event_block_date_event_range">Data bloku musi mieścić się w datach wydarzenia</span>
            </div>
        `;
        const input = form.querySelector("input");
        const formValidator = {
            element: form,
            findFormErrorElements(inputElement, failedValidatorNames = []) {
                const associated = [...form.querySelectorAll(`[data-form-error-for="${inputElement.id}"]`)];
                if (!failedValidatorNames.length) {
                    return associated;
                }
                const generalErrorElements = associated.filter((errorElement) => !errorElement.hasAttribute("data-form-error-on"));
                const specificErrorElements = failedValidatorNames.flatMap((validatorName) => {
                    return [...form.querySelectorAll(`[data-form-error-on="${validatorName}"]`)];
                });
                return [...generalErrorElements, ...specificErrorElements];
            }
        };
        scopeAccountFormErrors(formValidator);

        expect(visibleMessages(formValidator, input, ["required"])).toEqual(["W tym polu wystąpił błąd"]);
        expect(visibleMessages(formValidator, input, ["event_block_date_event_range"])).toEqual([
            "Data bloku musi mieścić się w datach wydarzenia"
        ]);
        expect(visibleMessages(formValidator, input, ["event_block_overlap"])).toEqual([
            "Bloki wydarzeń nie mogą się pokrywać"
        ]);
    });
});
