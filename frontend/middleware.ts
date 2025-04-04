import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";
import  getSession  from "@/lib/session";

const protectedRoutes = {
  "/dashboard/admin": ["Admin"],
  "/dashboard/security": ["Security Engineer"],
  "/dashboard/software": ["Software Engineer"],
  "/dashboard/manager": ["Manager"],
  "/pending-approval": ["Pending"],
};

export async function middleware(request: NextRequest) {
  const session = await getSession();

  const pathname = request.nextUrl.pathname;

  
  const allowedRoles = Object.entries(protectedRoutes).find(([route]) =>
    pathname.startsWith(route)
  )?.[1];

  
  if (!allowedRoles) return NextResponse.next();

  
  if (!session?.id) {
    return NextResponse.redirect(new URL("/login", request.url));
  }

  
  const userRole = session.role;

  
  if (userRole && !allowedRoles.includes(userRole)) {
    return NextResponse.redirect(new URL("/403", request.url));
  }

  return NextResponse.next();
}

export const config = {
  matcher: ["/dashboard/:path*", "/pending-approval"],
};
