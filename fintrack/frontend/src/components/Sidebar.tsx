import React from 'react'
import { NavLink } from 'react-router-dom'
import { LayoutDashboard, ArrowLeftRight, UploadCloud, Plus, Sun, Moon } from 'lucide-react'

interface SidebarProps {
  onOpenQuickAdd: () => void
  currentTheme: 'light' | 'dark'
  onToggleTheme: () => void
}

export const Sidebar: React.FC<SidebarProps> = ({
  onOpenQuickAdd,
  currentTheme,
  onToggleTheme,
}) => {
  return (
    <>
      {/* Desktop Sidebar */}
      <aside className="sidebar-desktop">
        <div className="sidebar-header">
          <div className="sidebar-brand">
            <span className="brand-dot"></span>
            <span className="brand-name">Fintrack</span>
          </div>
          <button
            onClick={onToggleTheme}
            className="theme-toggle-btn"
            title={`Switch to ${currentTheme === 'light' ? 'dark' : 'light'} theme`}
            aria-label="Toggle color theme"
          >
            {currentTheme === 'light' ? <Moon size={15} strokeWidth={1.5} /> : <Sun size={15} strokeWidth={1.5} />}
          </button>
        </div>

        <div className="sidebar-quick-add">
          <button onClick={onOpenQuickAdd} className="quick-add-btn">
            <Plus size={16} strokeWidth={1.5} />
            <span>Quick add</span>
            <kbd className="kbd-shortcut">N</kbd>
          </button>
        </div>

        <nav className="sidebar-nav">
          <NavLink
            to="/"
            end
            className={({ isActive }) => `nav-item ${isActive ? 'active' : ''}`}
          >
            <LayoutDashboard size={17} strokeWidth={1.5} />
            <span>Overview</span>
          </NavLink>

          <NavLink
            to="/transactions"
            className={({ isActive }) => `nav-item ${isActive ? 'active' : ''}`}
          >
            <ArrowLeftRight size={17} strokeWidth={1.5} />
            <span>Transactions</span>
          </NavLink>

          <NavLink
            to="/import"
            className={({ isActive }) => `nav-item ${isActive ? 'active' : ''}`}
          >
            <UploadCloud size={17} strokeWidth={1.5} />
            <span>Import</span>
          </NavLink>
        </nav>
      </aside>

      {/* Mobile Bottom Tab Bar */}
      <nav className="bottom-tab-bar" aria-label="Mobile navigation">
        <NavLink
          to="/"
          end
          className={({ isActive }) => `tab-item ${isActive ? 'active' : ''}`}
        >
          <LayoutDashboard size={20} strokeWidth={1.5} />
          <span>Overview</span>
        </NavLink>

        <NavLink
          to="/transactions"
          className={({ isActive }) => `tab-item ${isActive ? 'active' : ''}`}
        >
          <ArrowLeftRight size={20} strokeWidth={1.5} />
          <span>Transactions</span>
        </NavLink>

        <button onClick={onOpenQuickAdd} className="tab-item tab-quick-add" aria-label="Quick add">
          <div className="tab-add-circle">
            <Plus size={20} strokeWidth={1.5} />
          </div>
          <span>Add</span>
        </button>

        <NavLink
          to="/import"
          className={({ isActive }) => `tab-item ${isActive ? 'active' : ''}`}
        >
          <UploadCloud size={20} strokeWidth={1.5} />
          <span>Import</span>
        </NavLink>
      </nav>
    </>
  )
}
