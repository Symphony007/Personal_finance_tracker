import React, { useState, useRef } from 'react'
import { UserProfile, ExportData } from '../modules/storage'
import { parsePaise, formatPaise, paiseToInputString } from '../modules/money'

interface ProfileScreenProps {
  profile: UserProfile
  expensesCount: number
  learnedCount: number
  onUpdateProfile: (profile: UserProfile) => Promise<void>
  onExportData: () => Promise<ExportData>
  onImportData: (raw: unknown) => Promise<{ success: boolean; error?: string; importedCount?: number }>
  onResetLearned: () => Promise<void>
  onClearAllData: () => Promise<void>
  onBack: () => void
}

export const ProfileScreen: React.FC<ProfileScreenProps> = ({
  profile,
  expensesCount,
  learnedCount,
  onUpdateProfile,
  onExportData,
  onImportData,
  onResetLearned,
  onClearAllData,
  onBack,
}) => {
  const [name, setName] = useState(profile.name)
  const [budgetInput, setBudgetInput] = useState(
    profile.monthlyBudgetPaise > 0 ? paiseToInputString(profile.monthlyBudgetPaise) : ''
  )
  const [statusMessage, setStatusMessage] = useState<{ type: 'success' | 'error'; text: string } | null>(null)
  const [isProcessing, setIsProcessing] = useState(false)
  const fileInputRef = useRef<HTMLInputElement>(null)

  const handleSaveProfile = async () => {
    const budgetPaise = parsePaise(budgetInput)
    await onUpdateProfile({
      name: name.trim(),
      monthlyBudgetPaise: budgetPaise,
    })
    setStatusMessage({ type: 'success', text: 'Profile settings updated' })
  }

  const handleExport = async () => {
    try {
      const exportObj = await onExportData()
      const jsonString = JSON.stringify(exportObj, null, 2)
      const blob = new Blob([jsonString], { type: 'application/json' })
      const url = URL.createObjectURL(blob)
      const a = document.createElement('a')
      const dateStr = new Date().toISOString().slice(0, 10)
      a.href = url
      a.download = `fintrack-backup-${dateStr}.json`
      document.body.appendChild(a)
      a.click()
      document.body.removeChild(a)
      URL.revokeObjectURL(url)
      setStatusMessage({ type: 'success', text: 'Backup downloaded successfully' })
    } catch {
      setStatusMessage({ type: 'error', text: 'Failed to export backup file' })
    }
  }

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0]
    if (!file) return

    setIsProcessing(true)
    setStatusMessage(null)

    try {
      const text = await file.text()
      let parsed: unknown
      try {
        parsed = JSON.parse(text)
      } catch {
        setStatusMessage({ type: 'error', text: 'Invalid JSON file: parsing failed' })
        setIsProcessing(false)
        return
      }

      const result = await onImportData(parsed)
      if (result.success) {
        setStatusMessage({
          type: 'success',
          text: `Import successful: ${result.importedCount ?? 0} expenses restored`,
        })
      } else {
        setStatusMessage({
          type: 'error',
          text: result.error || 'Import rejected: file format or version invalid',
        })
      }
    } catch {
      setStatusMessage({ type: 'error', text: 'Failed to read backup file' })
    } finally {
      setIsProcessing(false)
      if (fileInputRef.current) {
        fileInputRef.current.value = ''
      }
    }
  }

  const handleClearAll = async () => {
    const confirmed = window.confirm(
      'Are you sure you want to delete all expenses, profile data, and learned rules? This cannot be undone.'
    )
    if (confirmed) {
      await onClearAllData()
      setStatusMessage({ type: 'success', text: 'All data has been cleared.' })
      onBack()
    }
  }

  const handleResetLearned = async () => {
    const confirmed = window.confirm(
      'Reset all learned category rules? Default category guessing will be used.'
    )
    if (confirmed) {
      await onResetLearned()
      setStatusMessage({ type: 'success', text: 'Learned category corrections reset.' })
    }
  }

  return (
    <div className="px-5 pb-24 space-y-6">
      {/* Back button */}
      <div className="flex items-center justify-between pt-2">
        <button
          type="button"
          onClick={onBack}
          className="min-h-[44px] flex items-center gap-1.5 text-sm font-medium text-[#c8f542] hover:underline focus-visible:outline-2 focus-visible:outline-[#c8f542]"
        >
          &larr; Back to Spending
        </button>
      </div>

      {statusMessage && (
        <div
          role="alert"
          className={`p-3 rounded-xl text-sm border ${
            statusMessage.type === 'success'
              ? 'bg-[#6fe3a1]/15 border-[#6fe3a1]/30 text-[#6fe3a1]'
              : 'bg-[#ff7a6b]/15 border-[#ff7a6b]/30 text-[#ff7a6b]'
          }`}
        >
          {statusMessage.text}
        </div>
      )}

      {/* Profile Details */}
      <section className="card p-5 space-y-4">
        <h2 className="text-sm font-semibold text-[#ededec]">User Profile</h2>

        <div>
          <label htmlFor="user-name" className="label block mb-1.5">
            Your Name
          </label>
          <input
            id="user-name"
            type="text"
            placeholder="e.g. Alex"
            value={name}
            onChange={(e) => setName(e.target.value)}
            className="field"
          />
        </div>

        <div>
          <label htmlFor="monthly-budget" className="label block mb-1.5">
            Monthly Spending Limit (₹)
          </label>
          <input
            id="monthly-budget"
            type="text"
            inputMode="decimal"
            placeholder="e.g. 50000 (leave blank for no limit)"
            value={budgetInput}
            onChange={(e) => setBudgetInput(e.target.value)}
            className="field"
          />
          <p className="text-xs text-[#848489] mt-1">
            {budgetInput
              ? `Limit set to ${formatPaise(parsePaise(budgetInput))}`
              : 'Optional. Adds comparison against target.'}
          </p>
        </div>

        <button
          type="button"
          onClick={handleSaveProfile}
          className="btn w-full text-sm font-semibold"
        >
          Save profile
        </button>
      </section>

      {/* App Stats Overview */}
      <section className="card p-5">
        <h2 className="text-sm font-semibold text-[#ededec] mb-3">Data Overview</h2>
        <div className="grid grid-cols-2 gap-3 text-center">
          <div className="p-3 rounded-xl bg-[#151617] border border-[#27282b]">
            <p className="text-2xl font-bold text-[#ededec]">{expensesCount}</p>
            <p className="label mt-0.5">Recorded Expenses</p>
          </div>
          <div className="p-3 rounded-xl bg-[#151617] border border-[#27282b]">
            <p className="text-2xl font-bold text-[#ededec]">{learnedCount}</p>
            <p className="label mt-0.5">Learned Rules</p>
          </div>
        </div>
      </section>

      {/* Backup and Data Actions */}
      <section className="card p-5 space-y-3">
        <h2 className="text-sm font-semibold text-[#ededec] mb-2">Data Management</h2>

        <button
          type="button"
          onClick={handleExport}
          className="w-full min-h-[44px] px-4 py-3 rounded-xl bg-[#151617] border border-[#27282b] flex items-center justify-between text-sm font-medium text-[#ededec] hover:border-[#a1a1a6] focus-visible:outline-2 focus-visible:outline-[#c8f542]"
        >
          <span>Export all data</span>
          <span className="text-xs text-[#a1a1a6] font-mono">JSON</span>
        </button>

        <button
          type="button"
          disabled={isProcessing}
          onClick={() => fileInputRef.current?.click()}
          className="w-full min-h-[44px] px-4 py-3 rounded-xl bg-[#151617] border border-[#27282b] flex items-center justify-between text-sm font-medium text-[#ededec] hover:border-[#a1a1a6] focus-visible:outline-2 focus-visible:outline-[#c8f542]"
        >
          <span>{isProcessing ? 'Validating...' : 'Import from backup file'}</span>
          <span className="text-xs text-[#a1a1a6] font-mono">.json</span>
        </button>
        <input
          ref={fileInputRef}
          type="file"
          accept=".json,application/json"
          onChange={handleFileChange}
          className="hidden"
          aria-label="Upload backup file"
        />

        <button
          type="button"
          onClick={handleResetLearned}
          className="w-full min-h-[44px] px-4 py-3 rounded-xl bg-[#151617] border border-[#27282b] flex items-center justify-between text-sm font-medium text-[#ededec] hover:border-[#a1a1a6] focus-visible:outline-2 focus-visible:outline-[#c8f542]"
        >
          <span>Reset learned categories</span>
          <span className="text-xs text-[#a1a1a6]">{learnedCount} rules</span>
        </button>

        <div className="pt-2">
          <button
            type="button"
            onClick={handleClearAll}
            className="w-full min-h-[44px] px-4 py-3 rounded-xl bg-[#ff7a6b]/10 border border-[#ff7a6b]/30 flex items-center justify-between text-sm font-semibold text-[#ff7a6b] hover:bg-[#ff7a6b]/20 focus-visible:outline-2 focus-visible:outline-[#ff7a6b]"
          >
            <span>Clear all data</span>
            <span>&rsaquo;</span>
          </button>
        </div>
      </section>

      <p className="text-xs text-[#848489] text-center pt-2">
        FinTrack stores all data locally and privately on this device. No network calls or accounts.
      </p>
    </div>
  )
}
