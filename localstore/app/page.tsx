"use client";
import { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { Search, Sparkles, ShoppingCart } from "lucide-react";
import Header from "@/components/Header";
import { getSupabase } from "@/lib/supabase";

type Product = {id:string;name:string;description:string|null;price:number;category:string|null;image_url:string|null;stores?:{store_name:string;city:string|null;province:string|null}|null};
const demo:Product[] = [
 {id:"d1",name:"Wireless Headphones",description:"Everyday wireless audio",price:1499,category:"Electronics",image_url:null,stores:{store_name:"Demo Gadgets",city:"Orani",province:"Bataan"}},
 {id:"d2",name:"Smart Watch",description:"A smart everyday companion",price:2299,category:"Electronics",image_url:null,stores:{store_name:"Tech Corner",city:"Manila",province:"Metro Manila"}},
 {id:"d3",name:"Classic Sneakers",description:"Casual everyday footwear",price:1899,category:"Fashion",image_url:null,stores:{store_name:"Street Finds",city:"Orani",province:"Bataan"}},
 {id:"d4",name:"Crossbody Bag",description:"A simple everyday bag",price:899,category:"Fashion",image_url:null,stores:{store_name:"Daily Carry",city:"Quezon City",province:"Metro Manila"}},
 {id:"d5",name:"Modern Desk Lamp",description:"Brighten your workspace",price:599,category:"Home",image_url:null,stores:{store_name:"Home Basics",city:"Balanga",province:"Bataan"}},
 {id:"d6",name:"Bluetooth Speaker",description:"Portable sound for every day",price:999,category:"Electronics",image_url:null,stores:{store_name:"Demo Gadgets",city:"Orani",province:"Bataan"}}
];
const icons:Record<string,string>={Electronics:"🎧",Fashion:"👜",Home:"💡",Sports:"⚽",Beauty:"✨"};
export default function Home(){
 const [products,setProducts]=useState<Product[]>(demo),[query,setQuery]=useState(""),[category,setCategory]=useState("All"),[loading,setLoading]=useState(true),[cart,setCart]=useState(0);
 useEffect(()=>{let alive=true;(async()=>{try{const sb=getSupabase();const {data,error}=await sb.from("products").select("id,name,description,price,category,image_url,stores(store_name,city,province)").eq("status","active").order("created_at",{ascending:false}).limit(60);if(!error&&data&&data.length&&alive)setProducts(data as unknown as Product[]);}catch{}finally{if(alive)setLoading(false);}})();return()=>{alive=false}},[]);
 const categories=["All","Electronics","Fashion","Home","Sports","Beauty"];
 const filtered=useMemo(()=>products.filter(p=>(category==="All"||p.category===category)&&(p.name.toLowerCase().includes(query.toLowerCase())||(p.description??"").toLowerCase().includes(query.toLowerCase()))),[products,category,query]);
 return <><Header/><main className="shell">
  <section className="hero"><div><span className="pill"><Sparkles size={13}/> YOUR PHILIPPINE MARKETPLACE</span><h1>Shop local.<br/>Discover more.</h1><p>Find great products from independent sellers and local businesses across the Philippines. Your next favorite find is just a search away.</p><Link href="/seller" className="btn" style={{background:"#ffe16a",color:"#4c2b9b"}}>Start selling <span>→</span></Link></div><div className="hero-art">🛍️📦</div></section>
  <div className="searchrow"><input className="search" aria-label="Search products" placeholder="Search products, categories..." value={query} onChange={e=>setQuery(e.target.value)}/><button className="btn" aria-label="Search"><Search size={18}/></button></div>
  <div className="sectionhead"><div><h2>Explore categories</h2><span className="muted">Find something you'll love</span></div></div>
  <div className="categories">{categories.map(c=><button key={c} className={`cat ${category===c?"active":""}`} onClick={()=>setCategory(c)}>{c==="All"?"✨":icons[c]??"🛒"} {c}</button>)}</div>
  <div className="sectionhead"><div><h2>Popular products</h2><span className="muted">{loading?"Connecting to marketplace…":`${filtered.length} products`}</span></div><span className="muted">₱ Philippine Peso</span></div>
  {filtered.length?<div className="grid">{filtered.map(p=><article className="card" key={p.id}><div className="product-image">{p.image_url?<img src={p.image_url} alt={p.name} style={{width:"100%",height:"100%",objectFit:"cover"}}/>:icons[p.category??""]??"🛍️"}</div><div className="cardbody"><span className="muted">{p.category??"General"}</span><h3>{p.name}</h3><div className="price">₱{Number(p.price).toLocaleString("en-PH",{minimumFractionDigits:2})}</div><div className="sellerline">🏪 {p.stores?.store_name??"LocalStore seller"}{p.stores?.city?` · ${p.stores.city}`:""}</div><button className="btn" onClick={()=>setCart(n=>n+1)}><ShoppingCart size={15}/> Add to cart</button></div></article>)}</div>:<div className="panel">No products found. Try another search or category.</div>}
  <section className="panel" style={{background:"#fff9e8"}}><h2>Have something to sell?</h2><p className="muted">Open your own LocalStore shop and reach customers near you and nationwide.</p><Link className="btn" href="/seller">Create your seller account</Link></section>
 </main><footer className="footer"><div className="shell"><strong>LocalStore</strong><p>Shop Local. Shop Smart.</p><small>© {new Date().getFullYear()} LocalStore. Marketplace demo.</small></div></footer><div style={{position:"fixed",bottom:18,right:18,background:"#fff",border:"1px solid #e9e4f1",borderRadius:99,padding:"10px 15px",boxShadow:"0 6px 24px #241b3b18",fontSize:13}}>🛒 Cart: {cart}</div></>;
}
