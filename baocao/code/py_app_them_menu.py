@app.context_processor
def them_menu():
    muc = [(url_for(ep), nhan, ep.split(".")[0] == request.blueprint)
           for ep, nhan in MENU if ep in app.view_functions]
    return {"menu": muc}
