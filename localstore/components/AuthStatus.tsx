"use client";
import Link from "next/link";
import { useEffect, useState } from "react";
import { getSupabase } from "@/lib/supabase";

export default function AuthStatus() {
  const [email,setEmail] = useState<string|null>(null);
  useEffect(() => {
    let active = true;
    try {
      const supabase = getSupabase();
      supabase.auth.getUser().then(({data}) => { if(active) setEmail(data.user?.email ?? null); });
      const {data:{subscription}} = supabase.auth.onAuthStateChange((_event,session) => setEmail(session?.user?.email ?? null));
      return () => { active=false; subscription.unsubscribe(); };
    } catch { return () => { active=false; }; }
  },[]);
  async function signOut() {
    await getSupabase().auth.signOut();
    setEmail(null);
    window.location.href="/";
  }
  return email
    ? <><span className="muted">{email}</span><button className="btn ghost" onClick={signOut}>Sign out</button></>
    : <Link className="btn secondary" href="/login">Sign in</Link>;
}
