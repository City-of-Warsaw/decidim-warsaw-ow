export function createEventBlock(data = {}) {
    const {
        index = 0,
        eventBlockStartAtDate = '',
        eventBlockStartAtTime = '',
        eventBlockEndAtDate = '',
        eventBlockEndAtTime = ''
    } = data;
    return $(`
        <div class="event-block">
            <div class="event-block__start-date">
                <input id="offer_event_blocks_attributes_${index}_start_at_date" data-validator="event_block_date_range" value="${eventBlockStartAtDate}" />
                <input id="offer_event_blocks_attributes_${index}_start_at_time" data-validator="event_block_date_range" value="${eventBlockStartAtTime}" />
            </div>
            <div class="event-block__end-date">
                <input id="offer_event_blocks_attributes_${index}_end_at_date" data-validator="event_block_date_range" value="${eventBlockEndAtDate}" />
                <input id="offer_event_blocks_attributes_${index}_end_at_time" data-validator="event_block_date_range" value="${eventBlockEndAtTime}"/>
            </div>
        </div>
    `);
}