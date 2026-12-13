import DashboardClient from "@/components/DashboardClient";
import { listEntries } from "@/lib/store";

export const dynamic = "force-dynamic";

export default async function HomePage() {
  const entries = await listEntries();
  return <DashboardClient initialEntries={entries} />;
}
