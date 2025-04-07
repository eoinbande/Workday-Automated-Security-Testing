'use server';
import db from "@/lib/db";
import getSession from "@/lib/session";
import { redirect } from "next/navigation";

export async function getManagerDashboardData() {
  
  const [users, teams, rawProjects, recentTestResults] = await Promise.all([
    db.user.findMany({
      select: {
        id: true,
        username: true,
        teamId: true,
        role: true,
        projects: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    }),
    db.team.findMany({
      select: {
        id: true,
        name: true,
      },
    }),
    db.project.findMany({
      include: {
        users: {
          select: {
            id: true,
            username: true,
            role: true,
            teamId: true,
          },
        },
        testResults: {
          orderBy: { timestamp: "desc" },
          take: 1,
          select: {
            repository: true,
            timestamp: true,
          },
        },
      },
    }),
    
    db.security_test_results.findMany({
      where: {
        projectId: { not: null },
      },
      orderBy: {
        timestamp: "desc",
      },
      distinct: ["projectId"],
      select: {
        id: true,
        commit_hash: true,
        projectId: true,
        timestamp: true,
      },
    }),
  ]);

  
  const recentCommitHashes = recentTestResults.map(r => r.commit_hash);

  const assertions = await db.assertions.findMany({
    where: {
      status: {
        in: ["fail", "failed", "Failed", "Fail"],
      },
      commit_hash: {
        in: recentCommitHashes,
      },
    },
    include: {
      securityTestResult: {
        select: {
          projectId: true,
          timestamp: true,
        },
      },
    },
  });

  
  const projects = rawProjects.map((project) => ({
    id: project.id,
    name: project.name,
    users: project.users,
    repository: project.testResults[0]?.repository ?? "unknown",
  }));

  
  const vulnerabilities = assertions
  .filter((a) => a.securityTestResult && a.securityTestResult.projectId !== null)
  .map((a) => ({
    id: a.id,
    title: a.name,
    projectId: a.securityTestResult!.projectId,
    severity: "fail" as const,
    timestamp: a.securityTestResult!.timestamp,
  }));


  return {
    users,
    teams,
    projects,
    vulnerabilities,
  };
}

export async function assignUserToTeam(userId: number, teamId: number | null) {
  await db.user.update({
    where: { id: userId },
    data: { teamId },
  });
}


export async function assignUserToProject(userId: number, projectIds: number[]) {
  await db.user.update({
    where: { id: userId },
    data: {
      projects: {
        set: projectIds.map((id) => ({ id })),
      },
    },
  });
}

export async function logout() {
  const session = await getSession();
  await session.destroy();
  redirect("/login");
}
