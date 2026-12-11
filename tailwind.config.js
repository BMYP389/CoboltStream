/** @type {import('tailwindcss').Config} */

// Light theme colours. This object is the single source for both pages.
// The rules that use them live in src/input.css and build into
// assets/tailwind.css, which both pages link.
const light = {
  page: '#E4E7EC',
  panel: '#F3F4F6',
  field: '#DDE1E7',
  band: '#E8EBF0',
  line: '#C9D0DA',
  chip: '#D6DBE2',
  hover: '#E8EBF0',
  current: '#DAE0E8',
  currentHover: '#D2D9E3',
  navHover: '#E2E6ED',
  navPressed: '#D5DCE5',
  navActive: '#DFE9F8',
  tile: '#E2ECFA',
  text: '#15181D',
  muted: '#4E5765',
  faint: '#5B6573',
  header: 'rgba(243, 244, 246, 0.88)',
  ring: 'rgba(15, 23, 42, 0.07)',
  shade: 'rgba(15, 23, 42, 0.05)'
};

module.exports = {
  darkMode: 'class',
  content: ['./index.html', './studio.html'],
  theme: {
    extend: {
      fontFamily: {
        sans: ['Inter', 'system-ui', '-apple-system', 'sans-serif']
      },
      colors: {
        cobalt: {
          50: '#EFF6FF',
          100: '#DBEAFE',
          200: '#BFDBFE',
          300: '#93C5FD',
          400: '#60A5FA',
          500: '#2563EB',
          600: '#0047AB',
          700: '#003580',
          800: '#00265C',
          900: '#00183D'
        },
        light
      }
    }
  }
};
