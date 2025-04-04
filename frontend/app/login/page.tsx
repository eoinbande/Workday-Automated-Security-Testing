// app/login/page.tsx
import getSession from "@/lib/session";
import { redirect } from "next/navigation";
import Login from "./login";

export default async function LoginPage() {
    const session = await getSession();

    if (session?.id && session?.role) {
        switch (session.role) {
            case "Admin":
                redirect("/dashboard/admin");
            case "Security Engineer":
                redirect("/dashboard/security");
            case "Software Engineer":
                redirect("/dashboard/software");
            case "Manager":
                redirect("/dashboard/manager");
            case "Pending":
                redirect("/pending-approval");
            default:
                redirect("/dashboard/admin");
        }
    }

    return <Login />;
}
