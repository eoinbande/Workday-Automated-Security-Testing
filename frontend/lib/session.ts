import { getIronSession } from "iron-session";
import { cookies } from "next/headers";

interface SessionContent {
    id?: number;
    role?: string;
}

export default async function getSession() {
    const cookieStore = await cookies();
    return getIronSession<SessionContent>(cookieStore, {
        cookieName: "delicious-karrot",
        password: process.env.COOKIE_PASSWORD!,
    });
}
