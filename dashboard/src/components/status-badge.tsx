import { Badge } from '@/components/ui/badge';
import { cn } from '@/lib/utils';

type Tone = 'neutral' | 'success' | 'warning' | 'danger' | 'info';

const TONES: Record<Tone, string> = {
  neutral: 'bg-muted text-muted-foreground border-transparent',
  success: 'bg-success-foreground text-success border-transparent',
  warning: 'bg-warning-foreground text-warning border-transparent',
  danger: 'bg-destructive/10 text-destructive border-transparent',
  info: 'bg-info-foreground text-info border-transparent',
};

export function StatusBadge({
  tone = 'neutral',
  children,
  className,
}: {
  tone?: Tone;
  children: React.ReactNode;
  className?: string;
}) {
  return (
    <Badge variant="outline" className={cn('font-medium capitalize', TONES[tone], className)}>
      {children}
    </Badge>
  );
}

/** Active or suspended, worded the same way everywhere. */
export function AccountStatus({ suspendedAt }: { suspendedAt: string | null }) {
  return suspendedAt ? (
    <StatusBadge tone="danger">Suspended</StatusBadge>
  ) : (
    <StatusBadge tone="success">Active</StatusBadge>
  );
}

const PAYOUT_TONES: Record<string, Tone> = {
  success: 'success',
  queued: 'info',
  processing: 'info',
  pending_approval: 'warning',
  failed: 'danger',
  reversed: 'danger',
};

export function PayoutStatus({ status }: { status: string }) {
  return (
    <StatusBadge tone={PAYOUT_TONES[status] ?? 'neutral'}>{status.replace(/_/g, ' ')}</StatusBadge>
  );
}

const MODERATION_TONES: Record<string, Tone> = {
  approved: 'success',
  rejected: 'danger',
  pending: 'warning',
};

export function ModerationStatus({ status }: { status: string }) {
  return <StatusBadge tone={MODERATION_TONES[status] ?? 'neutral'}>{status}</StatusBadge>;
}
