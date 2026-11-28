import React from 'react';
import { AddButton, AddButtonProps } from './AddButton';

export type AddPillProps = AddButtonProps;

/**
 * @deprecated Use AddButton instead.
 */
export function AddPill(props: AddPillProps) {
  return <AddButton {...props} />;
}
