import React, { createContext, useContext, useState, useEffect, ReactNode } from 'react';

// Replaced by real Supabase auth in Stage 14

export type AuthStatus = 'loading' | 'signedOut' | 'needsSetup' | 'signedIn';
export type Profile = { name: string; email: string };
export type Opening = { bankMinor: number; cashMinor: number };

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

export function AuthProvider({ children }: { children: ReactNode }) {
  const [status, setStatus] = useState<AuthStatus>('loading');
  const [profile, setProfile] = useState<Profile | null>(null);
  const [opening, setOpening] = useState<Opening | null>(null);

  useEffect(() => {
    // Fake checking for a saved session (400 ms)
    const timer = setTimeout(() => {
      setStatus('signedOut');
    }, 400);
    return () => clearTimeout(timer);
  }, []);

  const signIn = async (email: string, _password: string) => {
    // Fake delay
    await new Promise((res) => setTimeout(res, 700));
    setProfile((prev) => {
      if (prev && prev.email.toLowerCase() === email.toLowerCase()) {
        return prev;
      }
      return {
        name: deriveNameFromEmail(email),
        email: email.trim(),
      };
    });
    setStatus('signedIn');
  };

  const signUp = async (name: string, email: string, _password: string) => {
    // Fake delay
    await new Promise((res) => setTimeout(res, 700));
    setProfile({
      name: name.trim(),
      email: email.trim(),
    });
    setStatus('needsSetup');
  };

  const completeSetup = async (balances: Opening) => {
    setOpening(balances);
    setStatus('signedIn');
  };

  const signOut = async () => {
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
