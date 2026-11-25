namespace FounderOs.Bridge.Domain;

public static class JobTransitions
{
    public static bool CanMove(JobStatus from, JobStatus to) => (from, to) switch
    {
        (JobStatus.Queued, JobStatus.Running) => true,
        (JobStatus.Queued, JobStatus.Cancelled) => true,
        (JobStatus.Running, JobStatus.WaitingGate) => true,
        (JobStatus.Running, JobStatus.Done) => true,
        (JobStatus.Running, JobStatus.Failed) => true,
        (JobStatus.Running, JobStatus.Cancelled) => true,
        (JobStatus.WaitingGate, JobStatus.Approved) => true,
        (JobStatus.WaitingGate, JobStatus.Rejected) => true,
        (JobStatus.WaitingGate, JobStatus.Revised) => true,
        _ => false,
    };
}
