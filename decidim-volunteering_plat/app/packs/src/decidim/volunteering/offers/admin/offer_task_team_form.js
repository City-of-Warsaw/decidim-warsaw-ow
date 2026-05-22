import {createBulkSelectionToggler} from "src/decidim/bulk_selection_toggler";
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

$(() => {
    const form = document.getElementById('offer-task-team-form');
    const memberListSelector = '.table-ow'
    const memberList = document.querySelector(memberListSelector);
    const memberCheckboxList = memberList.querySelectorAll('input[type="checkbox"]');
    const taskTeamLeaderSelect = document.getElementById('offer_task_team_leader');

    createFormSubmitGuard(form, { formActionsRoot: '.form-actions' });

    createBulkSelectionToggler({
        wrapperElementSelector: memberList,
        onCheckboxSelect: (event) => {
            const checked = event.target.checked;
            const memberId = event.target.value;
            updateTaskTeamLeaderVisibility(memberId, checked);
            updateTaskTeamLeaderSelection(memberId, checked);
        },
        onCheckboxDeselect: (event) => {
            const checked = event.target.checked;
            const memberId = event.target.value;
            updateTaskTeamLeaderVisibility(memberId, checked);
            updateTaskTeamLeaderSelection(memberId, checked);
        }
    });

    const updateTaskTeamLeaderSelection = (memberId, checked) => {
        if (taskTeamLeaderSelect.value === memberId && !checked) {
            taskTeamLeaderSelect.value = '';
        }
    }

    const updateTaskTeamLeaderVisibility = (memberId, checked) => {
        [...taskTeamLeaderSelect.options].forEach(option => {
            if (!option.value || option.value !== memberId) {
                return;
            }
            option.classList.toggle('hide', !checked)
        })
    }

    memberCheckboxList.forEach(element => {
        const checked = element.checked;
        const memberId = element.value;

        updateTaskTeamLeaderVisibility(memberId, checked);
    })
})
