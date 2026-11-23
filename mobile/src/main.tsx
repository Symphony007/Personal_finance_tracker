import React from 'react'
import ReactDOM from 'react-dom/client'
import App from './App'
import './index.css'

// Request persistent storage on first load for offline local-first PWA data integrity
if (typeof navigator !== 'undefined' && navigator.storage && navigator.storage.persist) {
  navigator.storage.persist().catch(() => {})
}

const rootEl = document.getElementById('root')
if (rootEl) {
  ReactDOM.createRoot(rootEl).render(
    <React.StrictMode>
      <App />
    </React.StrictMode>
  )
}
