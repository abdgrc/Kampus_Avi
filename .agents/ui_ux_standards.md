# Campus Quest - UI/UX & Pixel-Art Standards

## 1. Visual Theme: Retro Dark Mystery RPG ("Protokol: Sessiz Kampüs")
- **Aesthetic:** 16-bit dark mystery / retro RPG atmosphere (sharp corners, `BorderRadius.zero`, crisp double pixel borders).
- **Color Palette:**
  - Background: Deep gloomy navy/charcoal (`#0D1117`, `#161B22`)
  - Dialogue Box: Crisp white (`#FFFFFF`) with thick black outer border (`#000000`) and inner pixel frame, dark readable text (`#111111`).
  - Status Colors:
    - `Locked`: Muted Gray (`#6E7681`)
    - `Ready`: Terminal Green (`#3FB950`)
    - `InProgress`: Amber/Gold (`#D29922`)
    - `Completed`: Cyan/Blue (`#58A6FF`)
    - `Error / Alert`: Crimson Red (`#F85149`)
- **Typography:** Turkish-character-compatible pixel font (e.g., `Pixelify Sans` via `google_fonts` or local asset) for headings/UI, with high-contrast readable sizing.

## 2. Atmosphere, Dialogue & Effects
- **Dialogue Boxes:** Story beats (T0 intro, station stories, T5 final twist) appear inside white pixelated dialogue boxes with a **typewriter text animation** (tappable to skip/complete instantly).
- **Character & Backdrop:** Gloomy campus backdrop with a shadowy Rector silhouette/portrait (`assets/images/`) that intensifies the mystery.
- **Lightning & Shake:** Subtle lightning flash overlay (`AnimationController`) and brief screen shake on key story moments or T0/T5 reveals.
- **Audio (`audioplayers`):** Optional dark ambient loop, thunder SFX, and typewriter tick. MUST include a persistent **Mute/Unmute** toggle button in the top AppBar.

## 3. Mandatory 6 Views (Assignment Requirement)
1. **Home Screen:** Scenario title, New Game, Continue Active Session (if exists), Past Sessions History.
2. **T0 Intro & Quest Map/List:** Story intro with "Görevi Kabul Et" CTA; Quest Map displaying the 2 named groups with Composite completion percentages, task statuses, and prerequisite locks.
3. **QR Scanner Screen:** Camera scanner (`mobile_scanner`) + **Manual Station Code Entry** (powered by `StationCodeInputAdapter`) clearly visible for Windows/emulator or camera-unavailable environments.
4. **Task Detail Screen:** Station story (containing logical clues), answer widget (MCQ / Numeric / Short Text), Hint button (`-10 pts`, idempotent), and post-completion next-station guidance.
5. **Clue Log Screen:** Dedicated list of all discovered clue fragments (`EKO`, `2026`, cipher note, etc.) accessible at any time.
6. **Final Reveal & Session History Screen:** EKO-2026 plot twist reveal, total score breakdown (max 500), Play Again, and Home buttons.

## 4. Accessibility & Error States (Bonus +5 UX Criteria)
- Always show explicit visual feedback for **Loading**, **Invalid QR / Wrong Answer**, and **Camera Unavailable** states.
- Never let a failed QR scan or wrong answer silently fail or alter unrelated UI state.
- Ensure sufficient contrast and clear Turkish messages for all locked prerequisites (e.g., "Önce T2 ve T3 görevlerini tamamlamalısın").
