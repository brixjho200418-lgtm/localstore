import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "LocalStore | Shop Local. Shop Smart.",
  description: "Discover products from local sellers and shops across the Philippines."
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en"><body>{children}</body></html>;
}
