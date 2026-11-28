import React, { createContext, useContext, useState, useCallback, useMemo } from 'react';

export interface ProfileSheetContextType {
  openProfile: () => void;
  closeProfile: () => void;
  isProfileOpen: boolean;
}

export const ProfileSheetContext = createContext<ProfileSheetContextType | null>(null);

export function useProfileSheet(): ProfileSheetContextType | null {
  return useContext(ProfileSheetContext);
}

export function ProfileSheetProvider({ children }: { children: React.ReactNode }) {
  const [isProfileOpen, setIsProfileOpen] = useState(false);

  const openProfile = useCallback(() => {
    setIsProfileOpen(true);
  }, []);

  const closeProfile = useCallback(() => {
    setIsProfileOpen(false);
  }, []);

  const value = useMemo(
    () => ({
      openProfile,
      closeProfile,
      isProfileOpen,
    }),
    [openProfile, closeProfile, isProfileOpen]
  );

  return (
    <ProfileSheetContext.Provider value={value}>
      {children}
    </ProfileSheetContext.Provider>
  );
}
