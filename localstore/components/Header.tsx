import Link from "next/link";
import { ShoppingBag, Store } from "lucide-react";
import AuthStatus from "./AuthStatus";

export default function Header() {
  return <header className="topbar"><div className="shell nav">
    <Link href="/" className="brand"><span className="brandmark"><ShoppingBag size={21}/></span><span>Local<span style={{color:"#7047eb"}}>Store</span></span></Link>
    <nav className="navlinks"><Link href="/">Shop</Link><Link href="/seller"><Store size={15} style={{verticalAlign:"middle"}}/> Sell on LocalStore</Link><Link href="/admin">Admin</Link><AuthStatus/></nav>
  </div></header>;
}
