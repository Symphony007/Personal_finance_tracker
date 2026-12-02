import React, { createContext, useContext, useState, useEffect, ReactNode } from 'react';
import { safeGetItem, safeSetItem, safeDeleteItem } from '../utils/secureStore';
import { getBootState, getDatabaseOrThrow, wipeDatabaseAndBindOwner } from '../db/databaseService';
import { bindOrVerifyOwner } from '../db/meta';
import { OwnerMismatchError } from '../db/types';
import { applySetupBalances } from '../db/seed';
import { defaultChangeNotifier } from '../db/changeNotifier';

// Replaced by real Supabase auth in Stage 14
// Session is a fake local stand-in; no real credentials are stored

export type AuthStatus = 'loading' | 'signedOut' | 'needsSetup' | 'signedIn';
export type Profile = { name: string; email: string };
export type Opening = { bankMinor: number; cashMinor: number };

export interface PendingOwnerMismatch {
  existingOwnerId: string;
  incomingUser: {
    mode: 'signIn' | 'signUp';
    name: string;
    email: string;
  };
}

interface StoredSession {
  status: 'signedIn' | 'needsSetup';
  profile: Profile;
  opening: Opening | null;
}

const SESSION_STORAGE_KEY = 'koshya.session.v0';

interface AuthContextType {
  status: AuthStatus;
  profile: Profile | null;
  opening: Opening | null;
  ownerMismatch: PendingOwnerMismatch | null;
  signIn: (email: string, password: string) => Promise<void>;
  signUp: (name: string, email: string, password: string) => Promise<void>;
  completeSetup: (opening: Opening) => Promise<void>;
  signOut: () => Promise<void>;
  resolveOwnerMismatchWipeAndContinue: () => Promise<void>;
  cancelOwnerMismatch: () => void;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

function capitalize(str: string): string {
  if (!str) return 'Friend';
  return str.charAt(0).toUpperCase() + str.slice(1).toLowerCase();
}

function deriveNameFromEmail(email: string): string {
  const localPart = email.split('@')[0] || '';
  const clean = localPart.replace(/[._-]+/g, ' ').trim();
  if (!clean) return 'Friend';
  return clean.split(' ').map(capitalize).join(' ');
}

function isValidSession(data: any): data is StoredSession {
  if (!data || typeof data !== 'object') return false;
  if (data.status !== 'signedIn' && data.status !== 'needsSetup') return false;
  if (!data.profile || typeof data.profile !== 'object') return false;
  if (typeof data.profile.name !== 'string' || typeof data.profile.email !== 'string') return false;

  if (data.opening !== null && data.opening !== undefined) {
    if (typeof data.opening !== 'object') return false;
    if (
      typeof data.opening.bankMinor !== 'number' ||
      typeof data.opening.cashMinor !== 'number'
    ) {
      return false;
    }
  }

  return true;
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [status, setStatus] = useState<AuthStatus>('loading');
  const [profile, setProfile] = useState<Profile | null>(null);
  const [opening, setOpening] = useState<Opening | null>(null);
  const [ownerMismatch, setOwnerMismatch] = useState<PendingOwnerMismatch | null>(null);

  useEffect(() => {
    let isMounted = true;

    async function loadStoredSession() {
      let resolvedStatus: AuthStatus = 'signedOut';
      let resolvedProfile: Profile | null = null;
      let resolvedOpening: Opening | null = null;

      try {
        const raw = await safeGetItem(SESSION_STORAGE_KEY);
        if (raw) {
          try {
            const parsed = JSON.parse(raw);
            if (isValidSession(parsed)) {
              resolvedProfile = parsed.profile;
              resolvedOpening = parsed.opening ?? null;
              resolvedStatus = parsed.status;
            } else {
              // Corrupted or invalid session data: treat as signed out and clear
              safeDeleteItem(SESSION_STORAGE_KEY).catch(() => {});
            }
          } catch (parseErr) {
            console.warn('[Auth] Failed to parse session JSON:', parseErr);
            safeDeleteItem(SESSION_STORAGE_KEY).catch(() => {});
          }
        }
      } catch (err) {
        console.warn('[Auth] Unexpected error during session load:', err);
      } finally {
        if (isMounted) {
          setProfile(resolvedProfile);
          setOpening(resolvedOpening);
          setStatus(resolvedStatus);
        }
      }
    }

    loadStoredSession();

    return () => {
      isMounted = false;
    };
  }, []);

  const persistSession = async (
    newStatus: 'signedIn' | 'needsSetup',
    newProfile: Profile,
    newOpening: Opening | null
  ) => {
    try {
      const sessionData: StoredSession = {
        status: newStatus,
        profile: newProfile,
        opening: newOpening,
      };
      await safeSetItem(SESSION_STORAGE_KEY, JSON.stringify(sessionData));
    } catch (e) {
      console.warn('[Auth] Failed to persist session:', e);
    }
  };

  const signIn = async (email: string, _password: string) => {
    // Fake network delay (700ms)
    await new Promise((res) => setTimeout(res, 700));

    const trimmedEmail = email.trim();
    const derivedName =
      profile && profile.email.toLowerCase() === trimmedEmail.toLowerCase()
        ? profile.name
        : deriveNameFromEmail(trimmedEmail);

    if (getBootState().status === 'ready') {
      try {
        bindOrVerifyOwner(
          getDatabaseOrThrow(),
          trimmedEmail.toLowerCase(),
          defaultChangeNotifier
        );
      } catch (err) {
        if (err instanceof OwnerMismatchError) {
          setOwnerMismatch({
            existingOwnerId: err.existingOwnerId,
            incomingUser: {
              mode: 'signIn',
              name: derivedName,
              email: trimmedEmail,
            },
          });
        }
        throw err;
      }
    }

    const newProfile: Profile = {
      name: derivedName,
      email: trimmedEmail,
    };

    setOwnerMismatch(null);
    setProfile(newProfile);
    setStatus('signedIn');
    await persistSession('signedIn', newProfile, opening);
  };

  const signUp = async (name: string, email: string, _password: string) => {
    // Fake network delay (700ms)
    await new Promise((res) => setTimeout(res, 700));

    const trimmedEmail = email.trim();
    const trimmedName = name.trim();

    if (getBootState().status === 'ready') {
      try {
        bindOrVerifyOwner(
          getDatabaseOrThrow(),
          trimmedEmail.toLowerCase(),
          defaultChangeNotifier
        );
      } catch (err) {
        if (err instanceof OwnerMismatchError) {
          setOwnerMismatch({
            existingOwnerId: err.existingOwnerId,
            incomingUser: {
              mode: 'signUp',
              name: trimmedName,
              email: trimmedEmail,
            },
          });
        }
        throw err;
      }
    }

    const newProfile: Profile = {
      name: trimmedName,
      email: trimmedEmail,
    };

    setOwnerMismatch(null);
    setProfile(newProfile);
    setOpening(null);
    setStatus('needsSetup');
    await persistSession('needsSetup', newProfile, null);
  };

  const resolveOwnerMismatchWipeAndContinue = async () => {
    if (!ownerMismatch) return;
    const { incomingUser } = ownerMismatch;

    const nextDbState = wipeDatabaseAndBindOwner(incomingUser.email.toLowerCase());
    if (nextDbState.status !== 'ready') {
      throw nextDbState.error ?? new Error('Could not re-initialize wiped database.');
    }

    const newProfile: Profile = {
      name: incomingUser.name,
      email: incomingUser.email,
    };

    setOwnerMismatch(null);
    setProfile(newProfile);
    setOpening(null);

    if (incomingUser.mode === 'signUp') {
      setStatus('needsSetup');
      await persistSession('needsSetup', newProfile, null);
    } else {
      setStatus('signedIn');
      await persistSession('signedIn', newProfile, null);
    }
  };

  const cancelOwnerMismatch = () => {
    setOwnerMismatch(null);
  };

  const completeSetup = async (balances: Opening) => {
    if (!profile) return;
    if (getBootState().status === 'ready') {
      applySetupBalances(getDatabaseOrThrow(), balances, defaultChangeNotifier);
    }
    setOpening(balances);
    setStatus('signedIn');
    await persistSession('signedIn', profile, balances);
  };

  const signOut = async () => {
    try {
      await safeDeleteItem(SESSION_STORAGE_KEY);
    } catch (e) {
      console.warn('[Auth] Failed to delete session:', e);
    }
    setProfile(null);
    setOpening(null);
    setStatus('signedOut');
  };

  return (
    <AuthContext.Provider
      value={{
        status,
        profile,
        opening,
        ownerMismatch,
        signIn,
        signUp,
        completeSetup,
        signOut,
        resolveOwnerMismatchWipeAndContinue,
        cancelOwnerMismatch,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth(): AuthContextType {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
}
