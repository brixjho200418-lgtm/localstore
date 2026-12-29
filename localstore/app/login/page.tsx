 "use client";
import { FormEvent, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import Header from "@/components/Header";
import { getSupabase } from "@/lib/supabase";
export default function Login(){
 const [mode,setMode]=useState<"signin"|"signup">("signin"),[email,setEmail]=useState(""),[password,setPassword]=useState(""),[message,setMessage]=useState(""),[busy,setBusy]=useState(false);
 const router=useRouter();
 async function submit(e:FormEvent){e.preventDefault();setBusy(true);setMessage("");try{const sb=getSupabase();if(mode==="signup"){const {error}=await sb.auth.signUp({email,password});if(error)throw error;setMessage("Account created. Check your email if confirmation is enabled, then sign in.");}else{const {error}=await sb.auth.signInWithPassword({email,password});if(error)throw error;router.push("/");router.refresh();}}catch(err){setMessage(err instanceof Error?err.message:"Something went wrong.");}finally{setBusy(false);}}
 return <><Header/><main className="shell"><section className="panel"><h1>{mode==="signin"?"Welcome back":"Create your LocalStore account"}</h1><p className="muted">Shop products or open your own seller store.</p><form className="form" onSubmit={submit}><label className="field">Email address<input required type="email" autoComplete="email" value={email} onChange={e=>setEmail(e.target.value)} placeholder="you@example.com"/></label><label className="field">Password<input required minLength={8} type="password" autoComplete={mode==="signin"?"current-password":"new-password"} value={password} onChange={e=>setPassword(e.target.value)} placeholder="At least 8 characters"/></label><button className="btn" disabled={busy}>{busy?"Please wait…":mode==="signin"?"Sign in":"Create account"}</button></form>{message&&<div className={`notice ${message.includes("created")?"success":"error"}`}>{message}</div>}<p className="muted">{mode==="signin"?"New to LocalStore?":"Already have an account?"} <button className="btn secondary" onClick={()=>{setMode(mode==="signin"?"signup":"signin");setMessage("")}}>{mode==="signin"?"Create account":"Sign in"}</button></p><p className="muted"><Link href="/">← Back to shopping</Link></p></section></main></>;
}
