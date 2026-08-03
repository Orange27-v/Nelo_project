import type { Metadata } from 'next';

import { Logo } from '@/components/logo';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';

import { LoginForm } from './login-form';

export const metadata: Metadata = { title: 'Sign in' };

// searchParams is a Promise on page props in Next 16.
export default async function LoginPage({
  searchParams,
}: {
  searchParams: Promise<{ next?: string; expired?: string }>;
}) {
  const { next, expired } = await searchParams;

  return (
    <main className="grid min-h-svh place-items-center bg-background p-6">
      <div className="w-full max-w-sm space-y-6">
        <div className="flex items-center gap-2.5">
          <Logo size={36} />
          <div className="leading-tight">
            <p className="font-semibold">Nelo</p>
            <p className="text-xs text-muted-foreground">Admin console</p>
          </div>
        </div>

        <Card>
          <CardHeader>
            <CardTitle>Sign in</CardTitle>
            <CardDescription>
              Administrator access. Your actions are recorded against your account.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <LoginForm next={next} expired={expired !== undefined} />
          </CardContent>
        </Card>
      </div>
    </main>
  );
}
