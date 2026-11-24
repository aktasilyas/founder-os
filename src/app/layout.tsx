import type { Metadata } from "next";
import Link from "next/link";
import { t } from "@/ui/messages.tr";
import "./globals.css";

export const metadata: Metadata = {
  title: "Founder OS",
  description: "Fikirden sıradaki işe: tek kapı, sert kurallar.",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="tr" className="h-full antialiased">
      <body className="flex min-h-full flex-col font-sans">
        <a href="#icerik" className="sr-only focus:not-sr-only focus:absolute focus:left-4 focus:top-2 focus:rounded-md focus:bg-background focus:px-3 focus:py-1 focus:ring-2 focus:ring-ring">
          {t.skipToContent}
        </a>
        <header className="border-b border-border">
          <nav className="mx-auto flex w-full max-w-3xl items-center gap-6 px-6 py-3 text-sm">
            <span className="font-semibold tracking-tight">{t.appName}</span>
            <Link href="/fikirler" className="text-muted-foreground hover:text-foreground focus-visible:text-foreground">
              {t.navIdeas}
            </Link>
          </nav>
        </header>
        {children}
      </body>
    </html>
  );
}
