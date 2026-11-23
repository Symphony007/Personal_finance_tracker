import React from 'react'
import { UserProfile } from '../modules/storage'

interface TopBarProps {
  title: string
  subtitle?: string
  profile: UserProfile
  isProfileOpen: boolean
  onToggleProfile: () => void
}

export const TopBar: React.FC<TopBarProps> = ({
  title,
  subtitle,
  profile,
  isProfileOpen,
  onToggleProfile,
}) => {
  const initial = profile.name ? profile.name.trim()[0].toUpperCase() : null

  return (
    <header className="px-5 pt-8 pb-4 flex items-center justify-between">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-[#ededec]">{title}</h1>
        {subtitle && <p className="text-xs text-[#a1a1a6] mt-0.5">{subtitle}</p>}
      </div>

      <button
        type="button"
        onClick={onToggleProfile}
        aria-label={isProfileOpen ? 'Back to Spending' : 'Profile'}
        className={`w-11 h-11 min-h-[44px] rounded-full bg-[#18191b] border border-[#27282b] grid place-items-center text-sm font-semibold transition-colors focus-visible:outline-2 focus-visible:outline-[#c8f542] ${
          isProfileOpen ? 'border-[#c8f542] text-[#c8f542]' : 'text-[#ededec] hover:border-[#ededec]/40'
        }`}
      >
        {isProfileOpen ? (
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round">
            <path d="M18 6L6 18M6 6l12 12" />
          </svg>
        ) : initial ? (
          <span>{initial}</span>
        ) : (
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round">
            <circle cx="12" cy="8" r="4" />
            <path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6" />
          </svg>
        )}
      </button>
    </header>
  )
}
