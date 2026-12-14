import { registerAbideValidator } from "./register_abide_validator";

export function eventBlockOverlapValidator(element) {
    const currentEventBlock = element.closest(".event-block");
    const blocksContainer = document.getElementById("blocks-container");
    if (!currentEventBlock || !blocksContainer) {
        return true;
    }
    const eventBlocks = [...blocksContainer.querySelectorAll(".event-block:not(.hidden)")];
    const currentEventBlockFilled = blockDatesSelected(currentEventBlock);

    if (!currentEventBlockFilled) {
        return true;
    }
    const currentBlockStartAt = new Date(currentEventBlock.querySelector('input[name*="[start_at]"]').value);
    const currentBlockEndAt = new Date(currentEventBlock.querySelector('input[name*="[end_at]"]').value);

    let valid = true;

    eventBlocks.forEach((block) => {
        if (currentEventBlock === block) {
            return;
        }
        const eventBlockDatesFilled = blockDatesSelected(block);

        if (!eventBlockDatesFilled) {
            return;
        }

        const blockStartAt = new Date(block.querySelector('input[name*="[start_at]"]').value);
        const blockEndAt = new Date(block.querySelector('input[name*="[end_at]"]').value);

        if ((currentBlockStartAt >= blockStartAt && currentBlockStartAt < blockEndAt) || currentBlockEndAt > blockStartAt && currentBlockEndAt <= blockEndAt) {
            valid = false;
        }
    });
    return valid;
}

function blockDatesSelected(block) {
    const blockStartAtDate = block.querySelector('input[id*="start_at_date"]').value;
    const blockStartAtTime = block.querySelector('input[id*="start_at_time"]').value;
    const blockEndAtDate = block.querySelector('input[id*="end_at_date"]').value;
    const blockEndAtTime = block.querySelector('input[id*="end_at_time"]').value;

    return [blockStartAtDate, blockStartAtTime, blockEndAtDate, blockEndAtTime].every((value) => value);
}

registerAbideValidator("event_block_overlap", eventBlockOverlapValidator);
