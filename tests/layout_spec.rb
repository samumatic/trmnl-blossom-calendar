# frozen_string_literal: true

require_relative 'support/layout_checks'

# Data that stretches the layout, drawn in every view on TRMNL OG and TRMNL X, landscape and portrait.
# The checks are in tests/support/layout_checks.rb; the clock and the calendar data are as in plugin_spec.rb.
RSpec.describe 'Blossom Calendar layout' do
  def fixture(name) = JSON.parse(File.read(File.join(__dir__, 'fixtures', name)))

  let(:now) { Time.utc(2026, 11, 9, 7) } # Monday 08:00 in Berlin
  let(:variables) { { 'trmnl' => { 'user' => { 'utc_offset' => 3600, 'time_zone_iana' => 'Europe/Berlin', 'locale' => 'de' } } } }
  let(:custom_fields) { { 'calendar_1' => 'caldav_1' } }

  def calendar(name, **fields) = { now:, variables:, data: { 'caldav_1' => fixture(name) }, custom_fields: custom_fields.merge(fields) }

  # Titles that wrap, a word longer than a line, a long title, 12-hour times and a two-week event.
  def long_text = calendar('long-text.json', 'calendar_name' => 'Familienkalender der Familie Schmidt-Oberhausen')
  # The same in English.
  def long_text_en = long_text.merge(custom_fields: long_text[:custom_fields].merge('language' => 'en'))
  # Four events a day for two weeks: more than any view holds.
  def many = calendar('many-events.json', 'days_ahead' => '14')
  # A calendar with nothing on.
  def nothing = { now:, variables:, data: { 'caldav_1' => fixture('caldav.json').merge('events' => []) }, custom_fields: }
  # A calendar plugin that has sent nothing yet.
  def no_data = { now:, variables:, data: {}, custom_fields: }

  it_behaves_like 'a layout that holds up',
                  'long titles' => :long_text, 'long English titles' => :long_text_en, 'more events than fit' => :many,
                  'a free week' => :nothing, 'no calendar data yet' => :no_data
end

# Today's date must keep clear of the inner circle of its wreath. The text box is no guide (it is taller and wider than
# the digits), so this draws the digits again on a canvas in the page's own font, at the places the page set them, and
# measures how close any inked pixel comes to the inside edge of the circle.
DATE_GAP_SCRIPT = <<~JS
  (() => {
    const day = document.querySelector('.bc-bloom .value');
    const circles = document.querySelectorAll('.bc-bloom svg circle');
    if (!day || !circles.length) return null;
    const ring = circles[circles.length - 1];
    const box = ring.getBoundingClientRect();
    const scale = box.width / (2 * ring.r.baseVal.value + parseFloat(getComputedStyle(ring).strokeWidth));
    const cx = (box.left + box.right) / 2, cy = (box.top + box.bottom) / 2;
    const inside = box.width / 2 - parseFloat(getComputedStyle(ring).strokeWidth) * scale;
    const style = getComputedStyle(day);
    const mark = document.createElement('span');
    mark.style.cssText = 'display:inline-block;width:0;height:0;vertical-align:baseline';
    day.appendChild(mark);
    const baseline = mark.getBoundingClientRect().bottom;
    mark.remove();
    const node = [...day.childNodes].find((n) => n.nodeType === Node.TEXT_NODE && n.textContent.trim());
    const S = 4, size = Math.ceil(box.width * S);
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = size;
    const ctx = canvas.getContext('2d');
    ctx.scale(S, S);
    ctx.translate(-box.left, -box.top);
    ctx.font = `${style.fontWeight} ${style.fontSize} ${style.fontFamily}`;
    ctx.textAlign = 'center';
    for (let i = 0; i < node.textContent.length; i++) {
      if (!node.textContent[i].trim()) continue;
      const range = document.createRange();
      range.setStart(node, i);
      range.setEnd(node, i + 1);
      const r = range.getBoundingClientRect();
      ctx.fillText(node.textContent[i], (r.left + r.right) / 2, baseline);
    }
    const ink = ctx.getImageData(0, 0, size, size).data;
    let gap = inside;
    for (let y = 0; y < size; y++) {
      for (let x = 0; x < size; x++) {
        if (ink[(y * size + x) * 4 + 3] < 128) continue;
        gap = Math.min(gap, inside - Math.hypot(box.left + (x + 0.5) / S - cx, box.top + (y + 0.5) / S - cy));
      }
    }
    return { day: node.textContent.trim(), gap: Math.round(gap * 10) / 10 };
  })()
JS

RSpec::Matchers.define :keep_the_date_clear_of_its_wreath do |by:|
  match { |screen| (@found = screen.evaluate(DATE_GAP_SCRIPT)) && @found['gap'] >= by }
  failure_message do |screen|
    next "expected today's date in a wreath on #{screen.inspect}, but found none" unless @found

    "expected #{@found['day']} at least #{by}px inside the wreath's inner circle on #{screen.inspect}, but it comes to #{@found['gap']}px"
  end
end

RSpec.describe "Blossom Calendar's date in its wreath" do
  let(:variables) { { 'trmnl' => { 'user' => { 'utc_offset' => 3600, 'time_zone_iana' => 'Europe/Berlin', 'locale' => 'de' } } } }

  # The digits that come closest to the circle (Inter, tabular): 2 and 7 reach into its corners on their own, 20 to 29
  # are the widest pairs and 12 sits off-centre. January 2027 has no holiday on these days.
  [2, 7, 12, 22].each do |day|
    LAYOUT_VIEWS.product(LAYOUT_SCREENS).each do |view, screen|
      it "keeps #{day} inside the circle in the #{view} view on #{layout_screen_name(screen)}" do
        drawn = trmnl.render(view:, **screen, now: Time.utc(2027, 1, day, 9), variables:)
        expect(drawn).to keep_the_date_clear_of_its_wreath(by: 2)
      end
    end
  end
end

# Each day's heading must have one of its events (or "nothing on") right under it. TRMNL's overflow engine can drop a
# day's first event to make room for "And N more" and keep that day's data-group-header, which then stands alone.
ORPHAN_HEADING_SCRIPT = <<~JS
  (() => {
    const shown = (el) => el.style.display !== 'none' && el.getBoundingClientRect().height > 0;
    const found = [];
    document.querySelectorAll('.bc-dayhead').forEach((head) => {
      if (!shown(head)) return;
      const block = head.closest('.item');
      if (block && [...block.children].some((c) => c !== head && shown(c))) return;
      let next = (block || head).nextElementSibling;
      while (next && !shown(next)) next = next.nextElementSibling;
      if (!block && next && next.classList.contains('item') && !next.hasAttribute('data-overflow-label')) return;
      found.push(head.textContent.trim());
    });
    return found;
  })()
JS

RSpec::Matchers.define :have_an_event_under_each_day do
  match { |screen| (@alone = screen.evaluate(ORPHAN_HEADING_SCRIPT)).empty? }
  failure_message { |screen| "expected an event under each day's heading on #{screen.inspect}, but #{@alone.join(', ')} stand alone" }
end

RSpec.describe "Blossom Calendar's day headings" do
  let(:variables) { { 'trmnl' => { 'user' => { 'utc_offset' => 3600, 'time_zone_iana' => 'Europe/Berlin', 'locale' => 'en' } } } }
  let(:many) { JSON.parse(File.read(File.join(__dir__, 'fixtures', 'many-events.json'))) }

  # The recipe preview (example events, as TRMNL's reviewers see it) on the day an orphan heading was reported, and a
  # calendar with more events than fit.
  {
    'the example events' => -> { { now: Time.utc(2026, 12, 13, 9), variables:, custom_fields: { 'language' => 'en' } } },
    'more events than fit' => lambda {
      { now: Time.utc(2026, 11, 9, 7), variables:, data: { 'caldav_1' => many },
        custom_fields: { 'calendar_1' => 'caldav_1', 'days_ahead' => '14', 'language' => 'en' } }
    }
  }.each do |name, inputs|
    (LAYOUT_VIEWS - %w[quadrant]).product(LAYOUT_SCREENS).each do |view, screen|
      it "keeps an event under each day with #{name} in the #{view} view on #{layout_screen_name(screen)}" do
        expect(trmnl.render(view:, **screen, **instance_exec(&inputs))).to have_an_event_under_each_day
      end
    end
  end
end
