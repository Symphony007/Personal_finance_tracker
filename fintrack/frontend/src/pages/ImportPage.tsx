import React, { useState, useRef } from 'react'
import type { Account, ImportSummary } from '../types'
import { api } from '../api'
import { UploadCloud, CheckCircle2, FileText, AlertCircle } from 'lucide-react'

interface ImportPageProps {
  accounts: Account[]
  onNavigateToUncategorized: () => void
}

export const ImportPage: React.FC<ImportPageProps> = ({ accounts, onNavigateToUncategorized }) => {
  const [selectedFile, setSelectedFile] = useState<File | null>(null)
  const [selectedAccountId, setSelectedAccountId] = useState<string>(() => {
    const bank = accounts.find((a) => a.type === 'bank')
    return bank ? bank.id : accounts[0]?.id || ''
  })
  const [bankFormat, setBankFormat] = useState<string>('generic')
  const [importing, setImporting] = useState<boolean>(false)
  const [result, setResult] = useState<ImportSummary | null>(null)
  const [error, setError] = useState<string | null>(null)

  const fileInputRef = useRef<HTMLInputElement>(null)

  const handleFileDrop = (e: React.DragEvent<HTMLDivElement>) => {
    e.preventDefault()
    if (e.dataTransfer.files && e.dataTransfer.files.length > 0) {
      setSelectedFile(e.dataTransfer.files[0])
      setError(null)
    }
  }

  const handleFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files && e.target.files.length > 0) {
      setSelectedFile(e.target.files[0])
      setError(null)
    }
  }

  const handleStartImport = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!selectedFile) {
      setError('Please choose a CSV statement file first.')
      return
    }

    if (!selectedAccountId) {
      setError('Please select an account.')
      return
    }

    setImporting(true)
    setError(null)
    setResult(null)

    try {
      const summary = await api.importCSV(selectedFile, selectedAccountId, bankFormat)
      setResult(summary)
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : 'Import failed'
      setError(msg)
    } finally {
      setImporting(false)
    }
  }

  return (
    <div className="import-page">
      <div className="page-header">
        <h1 className="page-title">Import statement</h1>
        <p className="page-subtitle">
          Upload bank CSV statements. Original files are safely archived in data/imports/ and duplicates are automatically skipped.
        </p>
      </div>

      <form onSubmit={handleStartImport} className="import-form">
        {/* Dropzone */}
        <div
          className={`dropzone ${selectedFile ? 'has-file' : ''}`}
          onDragOver={(e) => e.preventDefault()}
          onDrop={handleFileDrop}
          onClick={() => fileInputRef.current?.click()}
        >
          <input
            ref={fileInputRef}
            type="file"
            accept=".csv,text/csv"
            onChange={handleFileChange}
            style={{ display: 'none' }}
          />

          {selectedFile ? (
            <div className="file-chosen-box">
              <FileText size={28} strokeWidth={1.5} className="file-icon" />
              <div className="file-info">
                <span className="file-name">{selectedFile.name}</span>
                <span className="file-size tnum">{(selectedFile.size / 1024).toFixed(1)} KB</span>
              </div>
              <span className="change-file-hint">Click to change</span>
            </div>
          ) : (
            <div className="dropzone-content">
              <UploadCloud size={32} strokeWidth={1.5} className="upload-icon" />
              <span className="dropzone-main-text">Drop your bank statement CSV here</span>
              <span className="dropzone-sub-text">or click to browse files</span>
            </div>
          )}
        </div>

        {/* Configuration Selects */}
        <div className="fields-row">
          <div className="field-col">
            <label className="field-label" htmlFor="account-select">Account</label>
            <select
              id="account-select"
              value={selectedAccountId}
              onChange={(e) => setSelectedAccountId(e.target.value)}
              className="select-input"
            >
              {accounts.map((acc) => (
                <option key={acc.id} value={acc.id}>
                  {acc.name} ({acc.type})
                </option>
              ))}
            </select>
          </div>

          <div className="field-col">
            <label className="field-label" htmlFor="bank-format-select">Bank format</label>
            <select
              id="bank-format-select"
              value={bankFormat}
              onChange={(e) => setBankFormat(e.target.value)}
              className="select-input"
            >
              <option value="generic">Generic CSV (Date, Description, Debit, Credit)</option>
              <option value="hdfc">HDFC Bank</option>
              <option value="sbi">State Bank of India (SBI)</option>
              <option value="icici">ICICI Bank</option>
            </select>
          </div>
        </div>

        {error && <div className="error-notice">{error}</div>}

        <div className="import-action-row">
          <button
            type="submit"
            className="submit-import-btn"
            disabled={!selectedFile || importing}
          >
            {importing ? 'Importing...' : 'Import statement'}
          </button>
        </div>
      </form>

      {/* Result Card */}
      {result && (
        <div className="import-result-card" role="status">
          <div className="result-header">
            <CheckCircle2 size={18} className="success-icon" strokeWidth={1.5} />
            <span className="result-title">Import completed</span>
          </div>

          <div className="result-summary-sentence">
            <strong>{result.imported_count} added</strong>, {result.duplicate_count} already there,{' '}
            {result.uncategorized_count} need a category.
          </div>

          {result.uncategorized_count > 0 && (
            <div className="result-action">
              <button onClick={onNavigateToUncategorized} className="link-button">
                <AlertCircle size={14} />
                <span>View {result.uncategorized_count} uncategorized transactions</span>
              </button>
            </div>
          )}
        </div>
      )}
    </div>
  )
}
