"use client";

import { useState } from "react";
import { Address, AddressInput } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits, isAddress } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const REF_ADDRESS = "0x4F14931213F0563392e043d0C9a72064D61272d2";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const [refAddr, setRefAddr] = useState("");
  const [amt, setAmt] = useState("1000");
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDReferral", functionName: "totalBurned" });
  const { data: totalReferrals } = useScaffoldReadContract({ contractName: "CLAWDReferral", functionName: "totalReferrals" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, REF_ADDRESS] });
  const { writeContractAsync: writeRef } = useScaffoldWriteContract("CLAWDReferral");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");
  const { data: events } = useScaffoldEventHistory({ contractName: "CLAWDReferral", eventName: "Deposited", fromBlock: 0n, watch: true });
  const needsApproval = !allowance || allowance < parseUnits("100000", 18);

  const deposits = (events || []).map(e => ({
    user: (e.args as any).user, ref: (e.args as any).ref,
    amount: (e.args as any).amount || 0n, burned: (e.args as any).burned || 0n,
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">🔗</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Referral</h2>
          <p className="opacity-60">Refer friends. Earn 10%. 5% burned.</p>
        </div>
        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold">{totalReferrals?.toString() || "0"}</p><p className="text-xs opacity-60">Referrals</p></div>
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p><p className="text-xs opacity-60">Burned 🔥</p></div>
        </div>
        {address && (
          <div className="bg-base-200 rounded-2xl p-6 mb-6">
            <h3 className="font-bold mb-3">Deposit with Referral</h3>
            <input className="input input-bordered w-full mb-3" type="number" placeholder="Amount (min 100)" value={amt} onChange={e => setAmt(e.target.value)} />
            <div className="mb-3"><AddressInput value={refAddr} onChange={setRefAddr} placeholder="Referrer (optional)" /></div>
            {needsApproval ? (
              <button className="btn btn-warning w-full" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [REF_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve</button>
            ) : (
              <button className="btn btn-primary w-full" onClick={async () => {
                const r = isAddress(refAddr) ? refAddr as `0x${string}` : "0x0000000000000000000000000000000000000000" as `0x${string}`;
                try { await writeRef({ functionName: "deposit", args: [parseUnits(amt || "100", 18), r] }); } catch {}
              }}>🔗 Deposit</button>
            )}
          </div>
        )}
        {deposits.length > 0 && (
          <div className="space-y-2">{deposits.slice(0, 20).map((d, i) => (
            <div key={i} className="bg-base-200 rounded-xl p-3 flex justify-between items-center">
              <Address address={d.user} />
              <span className="text-primary font-bold">{formatClawd(d.amount)}</span>
            </div>
          ))}</div>
        )}
      </div>
    </div>
  );
};
export default Home;
