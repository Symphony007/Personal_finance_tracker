/** @type {import('jest').Config} */
module.exports = {
  preset: 'ts-jest',
  testEnvironment: 'node',
  globals: {
    __DEV__: true,
  },
  roots: ['<rootDir>/src', '<rootDir>/__tests__'],
  testMatch: ['**/__tests__/**/*.test.ts', '**/*.test.ts'],
  moduleFileExtensions: ['ts', 'tsx', 'js', 'jsx', 'json'],
  transform: {
    '^.+\\.[tj]sx?$': [
      'ts-jest',
      {
        tsconfig: {
          module: 'commonjs',
          esModuleInterop: true,
          allowJs: true,
          strict: true,
          types: ['jest', 'node'],
        },
      },
    ],
  },
  transformIgnorePatterns: ['/node_modules/(?!(uuid)/)'],
  moduleNameMapper: {
    '^expo-sqlite$': '<rootDir>/__tests__/mocks/expo-sqlite.mock.ts',
    '^expo-file-system$': '<rootDir>/__tests__/mocks/expo-file-system.mock.ts',
    '^expo-constants$': '<rootDir>/__tests__/mocks/expo-constants.mock.ts',
    '^expo-sharing$': '<rootDir>/__tests__/mocks/expo-sharing.mock.ts',
    '^expo-secure-store$': '<rootDir>/__tests__/mocks/expo-secure-store.mock.ts',
  },
};
