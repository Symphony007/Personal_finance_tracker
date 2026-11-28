import React, { createContext, useContext, useState, useEffect, ReactNode } from 'react';
import * as SecureStore from 'expo-secure-store';

// Replaced by real Supabase auth in Stage 14
// Session is a fake local stand-in; no real credentials are stored

export type AuthStatus = 'loading' | 'signedOut' | 'needsSetup' | 'signedIn';
export type Profile = { name: string; email: string };
export type Opening = { bankMinor: number; cashMinor: number };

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
  signIn: (email: string, password: string) => Promise<void>;
  signUp: (name: string, email: string, password: string) => Promise<void>;
  completeSetup: (opening: Opening) => Promise<void>;
  signOut: () => Promise<void>;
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

  useEffect(() => {
    let isMounted = true;

    async function loadStoredSession() {
      try {
        const raw = await SecureStore.getItemAsync(SESSION_STORAGE_KEY);
        if (!raw) {
          if (isMounted) setStatus('signedOut');
          return;
        }

        const parsed = JSON.parse(raw);
        if (isValidSession(parsed)) {
          if (isMounted) {
            setProfile(parsed.profile);
            setOpening(parsed.opening ?? null);
            setStatus(parsed.status);
          }
        } else {
          // Corrupted or invalid session data: treat as signed out
          await SecureStore.deleteItemAsync(SESSION_STORAGE_KEY).catch(() => {});
          if (isMounted) {
            setProfile(null);
            setOpening(null);
            setStatus('signedOut');
          }
        }
      } catch (err) {
        // Defensive: never crash on storage failure or JSON parse error
        await SecureStore.deleteItemAsync(SESSION_STORAGE_KEY).catch(() => {});
        if (isMounted) {
          setProfile(null);
          setOpening(null);
          setStatus('signedOut');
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
      await SecureStore.setItemAsync(
        SESSION_STORAGE_KEY,
        JSON.stringify(sessionData)
      );
    } catch (e) {
      // Storage error logged in dev, never crashes app
      if (__DEV__) {
        console.warn('Failed to persist session to SecureStore', e);
      }
    }
  };

  const signIn = async (email: string, _password: string) => {
    // Fake network delay (700ms)
    await new Promise((res) => setTimeout(res, 700));

    const newProfile: Profile = {
      name: profile && profile.email.toLowerCase() === email.toLowerCase()
        ? profile.name
        : deriveNameFromEmail(email),
      email: email.trim(),
    };

    setProfile(newProfile);
    setStatus('signedIn');
    await persistSession('signedIn', newProfile, opening);
  };

  const signUp = async (name: string, email: string, _password: string) => {
    // Fake network delay (700ms)
    await new Promise((res) => setTimeout(res, 700));

    const newProfile: Profile = {
      name: name.trim(),
      email: email.trim(),
    };

    setProfile(newProfile);
    setOpening(null);
    setStatus('needsSetup');
    await persistSession('needsSetup', newProfile, null);
  };

  const completeSetup = async (balances: Opening) => {
    if (!profile) return;
    setOpening(balances);
    setStatus('signedIn');
    await persistSession('signedIn', profile, balances);
  };

  const signOut = async () => {
    try {
      await SecureStore.deleteItemAsync(SESSION_STORAGE_KEY);
    } catch (e) {
      if (__DEV__) {
        console.warn('Failed to delete session from SecureStore', e);
      }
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
        signIn,
        signUp,
        completeSetup,
        signOut,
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
