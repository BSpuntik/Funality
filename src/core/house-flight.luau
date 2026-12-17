-- Reuse the imported, verified house-barrier procedure before moving house toys outside.
function Rig:ensureHouseBarrier(gen)
    if SharedState.BarrierDisabled then return end
    local barrier
    for _,other in ipairs(FunControllers)do if other.title=="House Barrier"then barrier=other;break end end
    assert(barrier and barrier.builder,"House Barrier is unavailable.")
    self:statusText("preparing house barrier")
    if not barrier.enabled and not barrier.working then barrier:start(barrier.builder);barrier:sync(true)end
    local deadline=os.clock()+35
    repeat
        self:check(gen)
        if SharedState.BarrierDisabled then return end
        if not barrier.enabled and not barrier.working then break end
        task.wait(.1)
    until os.clock()>deadline
    self:check(gen)
    assert(SharedState.BarrierDisabled,"House Barrier could not be verified. Use Retry after fixing its notification.")
end
